import sys

rc = sys.argv[1]
lines = open('build.log').read().splitlines()
tail = lines[-120:]
msg = 'BUILD FAILED (exit %s).\n' % rc + '\n'.join(tail)
encoded = msg.replace('%', '%25').replace('\r', '%0D').replace('\n', '%0A')
print('::error::' + encoded)
"