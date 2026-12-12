import { defineConfig } from "@playwright/test";

export default defineConfig({
  testDir: ".",
  outputDir: "/out/test-results",
  reporter: [["list"], ["junit", { outputFile: "/out/playwright-junit.xml" }], ["html", { outputFolder: "/out/playwright-report", open: "never" }]],
  use: { baseURL: process.env.BASE_URL, viewport: { width: 1400, height: 900 }, screenshot: "on" },
});
