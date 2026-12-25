#!/usr/bin/env node
"use strict";

const localtunnel = require("localtunnel");

const port = Number.parseInt(
  process.env.TUNNEL_PORT || process.argv[2] || "11434",
  10
);
const localHost = process.env.TUNNEL_LOCAL_HOST || process.argv[3] || "127.0.0.1";

(async () => {
  try {
    const options = {
      port,
      local_host: localHost,
    };

    if (process.env.LOCALTUNNEL_SUBDOMAIN) {
      options.subdomain = process.env.LOCALTUNNEL_SUBDOMAIN;
    }

    const tunnel = await localtunnel(options);

    // The workflow reads this line to obtain the public URL.
    console.log(`LOCALTUNNEL_URL=${tunnel.url}`);

    const shutdown = () => {
      try {
        tunnel.close();
      } catch (_) {
        // Ignore close errors during shutdown.
      }
      process.exit(0);
    };

    process.on("SIGINT", shutdown);
    process.on("SIGTERM", shutdown);

    tunnel.on("close", () => {
      console.log("LOCALTUNNEL_CLOSED");
      process.exit(0);
    });

    tunnel.on("error", (err) => {
      console.error("LOCALTUNNEL_ERROR", err && err.stack ? err.stack : err);
      process.exit(1);
    });
  } catch (err) {
    console.error("LOCALTUNNEL_START_ERROR", err && err.stack ? err.stack : err);
    process.exit(1);
  }
})();
