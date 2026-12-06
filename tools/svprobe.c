/* svprobe.c — 45s headless probe: does the LOC engine emit SV info and
 * position reports at all? (round 146 follow-up: "no position data" vs
 * "not displayed"). Same recipe as the GUI's GnssCtl SV client, plus a
 * position-report tap. User-space AF_QIPCRTR only, no privileges. */
#include <libqrtr-glib.h>
#include <libqmi-glib.h>
#include <glib.h>
#include <stdio.h>

static GMainLoop *loop;
static int n_sv = 0, n_pos = 0;

static gboolean on_timeout(gpointer ud) {
	(void) ud;
	g_print("TIMEOUT-EOF (sv=%d pos=%d)\n", n_sv, n_pos);
	g_main_loop_quit(loop);
	return G_SOURCE_REMOVE;
}

static void on_sv(QmiClientLoc *c, QmiIndicationLocGnssSvInfoOutput *out,
		  gpointer ud) {
	(void) c; (void) ud;
	GArray *list = NULL;
	if (!qmi_indication_loc_gnss_sv_info_output_get_list(out, &list, NULL))
		return;
	int gps = 0, glo = 0, bds = 0, gal = 0, sbas = 0;
	float mx = 0;
	for (guint i = 0; i < list->len; i++) {
		QmiIndicationLocGnssSvInfoOutputListElement *e =
			&g_array_index(list,
				QmiIndicationLocGnssSvInfoOutputListElement, i);
		switch (e->system) {
		case QMI_LOC_SYSTEM_GPS: gps++; break;
		case QMI_LOC_SYSTEM_GLONASS: glo++; break;
		case QMI_LOC_SYSTEM_COMPASS: bds++; break;
		case QMI_LOC_SYSTEM_GALILEO: gal++; break;
		case QMI_LOC_SYSTEM_SBAS: sbas++; break;
		}
		if (e->signal_to_noise_ratio_bhz > mx)
			mx = e->signal_to_noise_ratio_bhz;
	}
	g_print("SV#%d: GPS %d GLO %d BDS %d GAL %d SBAS %d total %u maxSNR %.1f\n",
		++n_sv, gps, glo, bds, gal, sbas, list->len, mx);
}

static void on_pos(QmiClientLoc *c, QmiIndicationLocPositionReportOutput *out,
		   gpointer ud) {
	(void) c; (void) ud;
	QmiLocSessionStatus ss = QMI_LOC_SESSION_STATUS_TIMEOUT;
	gboolean has = qmi_indication_loc_position_report_output_get_session_status(
		out, &ss, NULL);
	double lat = 0, lon = 0;
	gboolean vlat = qmi_indication_loc_position_report_output_get_latitude(
		out, &lat, NULL);
	gboolean vlon = qmi_indication_loc_position_report_output_get_longitude(
		out, &lon, NULL);
	g_print("POS#%d: session_status=%d%s lat=%.6f%s lon=%.6f%s\n",
		++n_pos, has ? (int)ss : -1, has ? "" : "(absent)",
		lat, vlat ? "" : "(invalid)", lon, vlon ? "" : "(invalid)");
}

static void on_eng(QmiClientLoc *c, QmiIndicationLocEngineStateOutput *out,
		   gpointer ud) {
	(void) c; (void) ud;
	gchar *s = g_strdup_printf("ENGINE-STATE indication arrived");
	g_print("%s\n", s);
	g_free(s);
}

static void fail(const char *what, GError *err) {
	g_print("FAIL %s: %s\n", what, err ? err->message : "?");
	g_main_loop_quit(loop);
}

static void st_done(GObject *src, GAsyncResult *res, gpointer ud) {
	GError *err = NULL;
	QmiMessageLocStartOutput *out = qmi_client_loc_start_finish(
		QMI_CLIENT_LOC(src), res, &err);
	gboolean ok = FALSE;
	if (out) {
		ok = qmi_message_loc_start_output_get_result(out, &err);
		qmi_message_loc_start_output_unref(out);
	}
	if (!ok) { fail("START", err); return; }
	g_print("START ok (waiting indications 60s)\n");
}

static void om_done(GObject *src, GAsyncResult *res, gpointer ud) {
	GError *err = NULL;
	QmiMessageLocSetOperationModeOutput *out =
		qmi_client_loc_set_operation_mode_finish(
			QMI_CLIENT_LOC(src), res, &err);
	gboolean ok = FALSE;
	if (out) {
		ok = qmi_message_loc_set_operation_mode_output_get_result(
			out, &err);
		qmi_message_loc_set_operation_mode_output_unref(out);
	}
	if (!ok) { fail("OPMODE", err); return; }
	g_print("OPMODE ok\n");
	QmiMessageLocStartInput *in = qmi_message_loc_start_input_new();
	qmi_message_loc_start_input_set_session_id(in, 7, NULL);
	qmi_message_loc_start_input_set_intermediate_report_state(in,
		QMI_LOC_INTERMEDIATE_REPORT_STATE_DISABLE, NULL);
	qmi_message_loc_start_input_set_minimum_interval_between_position_reports(
		in, 1000, NULL);
	qmi_message_loc_start_input_set_fix_recurrence_type(in,
		QMI_LOC_FIX_RECURRENCE_TYPE_REQUEST_PERIODIC_FIXES, NULL);
	qmi_client_loc_start(QMI_CLIENT_LOC(src), in, 10000, NULL,
		st_done, NULL);
	qmi_message_loc_start_input_unref(in);
}

static void reg_done(GObject *src, GAsyncResult *res, gpointer ud) {
	GError *err = NULL;
	QmiMessageLocRegisterEventsOutput *out =
		qmi_client_loc_register_events_finish(
			QMI_CLIENT_LOC(src), res, &err);
	gboolean ok = FALSE;
	if (out) {
		ok = qmi_message_loc_register_events_output_get_result(
			out, &err);
		qmi_message_loc_register_events_output_unref(out);
	}
	if (!ok) { fail("REG_EVENTS", err); return; }
	g_print("REG ok\n");
	QmiMessageLocSetOperationModeInput *in =
		qmi_message_loc_set_operation_mode_input_new();
	qmi_message_loc_set_operation_mode_input_set_operation_mode(in,
		QMI_LOC_OPERATION_MODE_MSB, NULL);
	qmi_client_loc_set_operation_mode(QMI_CLIENT_LOC(src), in, 10000,
		NULL, om_done, NULL);
	qmi_message_loc_set_operation_mode_input_unref(in);
}

static void cl_done(GObject *src, GAsyncResult *res, gpointer ud) {
	GError *err = NULL;
	QmiClient *cl = qmi_device_allocate_client_finish(
		QMI_DEVICE(src), res, &err);
	if (!cl) { fail("ALLOC", err); return; }
	g_print("CLIENT ok\n");
	g_signal_connect(cl, "gnss-sv-info", G_CALLBACK(on_sv), NULL);
	g_signal_connect(cl, "position-report", G_CALLBACK(on_pos), NULL);
	g_signal_connect(cl, "engine-state", G_CALLBACK(on_eng), NULL);

	QmiMessageLocRegisterEventsInput *in =
		qmi_message_loc_register_events_input_new();
	qmi_message_loc_register_events_input_set_event_registration_mask(in,
		(QmiLocEventRegistrationFlag)(
			QMI_LOC_EVENT_REGISTRATION_FLAG_POSITION_REPORT |
			QMI_LOC_EVENT_REGISTRATION_FLAG_GNSS_SATELLITE_INFO |
			QMI_LOC_EVENT_REGISTRATION_FLAG_ENGINE_STATE |
			(QmiLocEventRegistrationFlag)0x40000000),
		NULL);
	qmi_message_loc_register_events_input_set_client_string_id(in,
		"MHAL", NULL);
	qmi_message_loc_register_events_input_set_client_type(in,
		QMI_LOC_CLIENT_TYPE_AFW, NULL);
	qmi_client_loc_register_events(QMI_CLIENT_LOC(cl), in, 10000, NULL,
		reg_done, NULL);
	qmi_message_loc_register_events_input_unref(in);
}

static void open_done(GObject *src, GAsyncResult *res, gpointer ud) {
	GError *err = NULL;
	if (!qmi_device_open_finish(QMI_DEVICE(src), res, &err)) {
		fail("OPEN", err);
		return;
	}
	g_print("OPEN ok\n");
	qmi_device_allocate_client(QMI_DEVICE(src), QMI_SERVICE_LOC,
		QMI_CID_NONE, 10000, NULL, cl_done, NULL);
}

static void dev_done(GObject *src, GAsyncResult *res, gpointer ud) {
	GError *err = NULL;
	QmiDevice *dev = qmi_device_new_from_node_finish(res, &err);
	if (!dev) { fail("DEVICE", err); return; }
	g_print("DEVICE ok\n");
	qmi_device_open(dev, QMI_DEVICE_OPEN_FLAGS_NONE, 10000, NULL,
		open_done, NULL);
}

static void bus_done(GObject *src, GAsyncResult *res, gpointer ud) {
	GError *err = NULL;
	QrtrBus *bus = qrtr_bus_new_finish(res, &err);
	if (!bus) { fail("BUS", err); return; }
	QrtrNode *node = NULL;
	for (GList *n = qrtr_bus_get_nodes(bus); n; n = n->next) {
		QrtrNode *nd = QRTR_NODE(n->data);
		for (GList *s = qrtr_node_get_service_info_list(nd); s;
		     s = s->next)
			if (qrtr_node_service_info_get_service(
				    (QrtrNodeServiceInfo *)s->data)
			    == QMI_SERVICE_LOC) { node = nd; break; }
		if (node) break;
	}
	if (!node) { fail("LOOKUP", NULL); return; }
	g_print("BUS ok, LOC node found\n");
	qmi_device_new_from_node(node, NULL, dev_done, NULL);
}

int main(int argc, char **argv) {
	(void) argc; (void) argv;
	loop = g_main_loop_new(NULL, FALSE);
	g_timeout_add_seconds(60, on_timeout, NULL);
	qrtr_bus_new(5000, NULL, bus_done, NULL);
	g_main_loop_run(loop);
	return 0;
}
