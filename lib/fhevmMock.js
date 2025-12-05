// lib/fhevmMock.js
export function mockEncrypt(value) {
  return Buffer.from(String(value)).toString('base64');
}

export function mockDecrypt(b64) {
  if (!b64) return "";
  const parts = b64.split(":");
  const decoded = parts.map(p => {
    try { return Buffer.from(p, 'base64').toString(); } catch (e) { return p; }
  });
  return decoded.join("|");
}
