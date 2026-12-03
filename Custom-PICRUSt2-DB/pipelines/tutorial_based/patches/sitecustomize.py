import os


def _disable_picrust2_tmp_cleanup() -> None:
    if os.environ.get("PICRUST2_KEEP_TMP") != "1":
        return
    try:
        import picrust2.util as util
    except Exception:
        return

    def _noop_cleanup(self):
        return

    def _noop_class_cleanup(cls, name, warn_message):
        return

    util.TemporaryDirectory.cleanup = _noop_cleanup
    util.TemporaryDirectory._cleanup = classmethod(_noop_class_cleanup)


_disable_picrust2_tmp_cleanup()
