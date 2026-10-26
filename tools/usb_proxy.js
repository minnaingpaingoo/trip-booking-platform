/**
 * Supabase USB Tunnel Proxy for Android Testing
 * 
 * Routes Supabase requests from Android USB (via adb reverse tcp:54321 tcp:54321)
 * directly through the PC's internet connection to bypass local ISP blocking.
 */
const http = require('http');
const https = require('https');
const { exec } = require('child_process');

const PORT = 54321;
const TARGET_HOST = 'qzfvfypclmrvojiblusw.supabase.co';

// 1. Establish ADB reverse port forwarding
exec('adb reverse tcp:54321 tcp:54321', (err, stdout, stderr) => {
  if (err) {
    console.log('[ADB] Warning: Could not run adb reverse automatically. Ensure phone is connected with USB debugging.');
  } else {
    console.log('[ADB] Successfully forwarded tcp:54321 to Android device.');
  }
});

// 2. Start HTTP Proxy Server
const server = http.createServer((req, res) => {
  // Health check endpoint probed by Flutter app
  if (req.url === '/auth/v1/health') {
    res.writeHead(200, { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' });
    res.end(JSON.stringify({ status: 200, name: 'GoTrue', version: 'v2.0.0' }));
    return;
  }

  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    res.writeHead(200, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, PATCH, OPTIONS',
      'Access-Control-Allow-Headers': '*',
    });
    res.end();
    return;
  }

  // Forward to Supabase Cloud
  const options = {
    hostname: TARGET_HOST,
    port: 443,
    path: req.url,
    method: req.method,
    headers: {
      ...req.headers,
      host: TARGET_HOST,
    },
  };

  const proxyReq = https.request(options, (proxyRes) => {
    const headers = { ...proxyRes.headers };
    headers['access-control-allow-origin'] = '*';
    res.writeHead(proxyRes.statusCode, headers);
    proxyRes.pipe(res);

    console.log(`[Tunnel] ${req.method} ${req.url} -> ${proxyRes.statusCode}`);
  });

  proxyReq.on('error', (err) => {
    console.error(`[Tunnel Error] ${req.method} ${req.url}:`, err.message);
    res.writeHead(502, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Proxy error', details: err.message }));
  });

  req.pipe(proxyReq);
});

server.listen(PORT, '0.0.0.0', () => {
  console.log('====================================================');
  console.log(`🚀 Supabase USB Tunnel Proxy active on port ${PORT}`);
  console.log(`Target Supabase Cloud: https://${TARGET_HOST}`);
  console.log('====================================================');
  console.log('Android device connected via USB will now route Supabase');
  console.log('traffic directly through your PC without connection errors.');
});
