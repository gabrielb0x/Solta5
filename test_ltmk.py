import os, sys, faulthandler
faulthandler.dump_traceback_later(15, exit=True)  # après 15s: affiche où ça bloque PUIS tue le process
sys.path[:0] = ['webui', 'core', 'probes']

print("import...", flush=True)
import micloud_ltmk as ml
print("import ok", flush=True)
print("fichier session:", os.path.exists(ml.SESSION_JSON), flush=True)
print("has_session:", ml.has_session(), flush=True)