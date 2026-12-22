import { bindings, defineConfig } from "cf/config";
import * as entrypoint from "./src/worker.js" with { type: "cf-worker" };

// The Roll Home site at rollhome.goodbran.com: static pages, plus a small
// Worker that serves the trailer in parts (see src/worker.js).
export default defineConfig({
  worker: {
    name: "rollhome-site",
    compatibilityDate: "2026-11-13",
    entrypoint,
    domains: ["rollhome.goodbran.com"],
    assets: {
      htmlHandling: "auto-trailing-slash",
      notFoundHandling: "404-page",
      runWorkerFirst: ["/media/*"],
    },
    env: { ASSETS: bindings.assets() },
  },
});
