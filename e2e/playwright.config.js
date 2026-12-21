const fs = require('fs');
const path = require('path');
const { defineConfig } = require('@playwright/test');

const jar = path.resolve(__dirname, '../backend/target/jahez-api-0.1.0.jar');
const web = path.resolve(__dirname, '../app/build/web');
const webSentry = path.resolve(__dirname, '../app/build/web-sentry');
fs.mkdirSync(path.join(__dirname, '.tmp'), { recursive: true });

// Without these the API would use a real database, AI model or mail service from your shell.
const env = { DATABASE_URL: '', OPENROUTER_API_KEY: '', RESEND_API_KEY: '', GOOGLE_CLIENT_ID: '', SENTRY_DSN: '', PAYMENTS_PROVIDER: 'test', JWT_SECRET: 'e2e', PORT: '8080' };

module.exports = defineConfig({
  testDir: 'tests',
  workers: 2,
  projects: [
    { name: 'app', testIgnore: /roles/, fullyParallel: true },
    // Staff and drivers see everyone's orders, so these run alone, after the rest.
    { name: 'roles', testMatch: /roles/, workers: 1, dependencies: ['app'] },
  ],
  timeout: 120_000,
  expect: { timeout: 15_000 },
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 1 : 0,
  reporter: process.env.CI ? [['list'], ['html', { open: 'never' }]] : 'list',
  use: {
    baseURL: 'http://localhost:5000',
    viewport: { width: 420, height: 900 },
    locale: 'en-US',
    trace: process.env.CI ? 'on-first-retry' : 'off',
    screenshot: 'only-on-failure',
  },
  webServer: [
    {
      // Fast kitchen and driver, so a whole delivery fits in one test. Reset links are read from this log.
      command: `java -jar "${jar}" --jahez.orders.step-seconds=6 --jahez.delivery.drive-seconds=8 --jahez.delivery.driver-wait-seconds=10 --logging.file.name="${path.join(__dirname, '.tmp', 'api.log')}"`,
      url: 'http://localhost:8080/api/health',
      env,
      timeout: 120_000,
      reuseExistingServer: false,
    },
    { command: `node serve.js "${web}" 5000`, url: 'http://localhost:5000', reuseExistingServer: false },
    // The same app built with a SENTRY_DSN: it starts differently, so it gets its own check.
    ...(fs.existsSync(webSentry)
      ? [{ command: `node serve.js "${webSentry}" 5001`, url: 'http://localhost:5001', reuseExistingServer: false }]
      : []),
  ],
});
