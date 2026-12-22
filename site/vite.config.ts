import { cloudflare } from "@cloudflare/vite-plugin";
import { defineConfig } from "vite";

export default defineConfig({
	plugins: [cloudflare()],
	environments: {
		client: {
			build: {
				rollupOptions: {
					input: {
						home: "index.html",
						support: "support/index.html",
						privacy: "privacy/index.html",
						notfound: "404.html",
					},
				},
			},
		},
	},
});
