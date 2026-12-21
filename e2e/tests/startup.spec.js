const { API, test, expect, open, guest, tap, button, says, addDish, openBag, placeOrder } = require('../helpers');
const fs = require('fs');
const path = require('path');

test('with the server down, the guest demo runs on this device and a whole order works', async ({ page }) => {
  await page.route(`${API}/**`, (r) => r.abort());
  await guest(page);
  await expect(says(page, /Demo data: the server isn't reachable/)).toBeVisible();
  await addDish(page, 'Mint Tea');
  await openBag(page);
  await placeOrder(page);
  await expect(says(page, "It's being made fresh right now.")).toBeVisible({ timeout: 30_000 });
});

test('the server going down mid-visit keeps the person signed in', async ({ page }) => {
  await guest(page);
  await page.route(`${API}/**`, (r) => r.abort());
  await open(page);
  await expect(says(page, 'Ahlan, Layla')).toBeVisible();
  await expect(says(page, /Demo data/)).toBeVisible();
  await page.unroute(`${API}/**`);
});

test.describe('built with a SENTRY_DSN', () => {
  test.skip(!fs.existsSync(path.join(__dirname, '../../app/build/web-sentry')), 'needs the app/build/web-sentry build');

  test('starts and signs a guest in', async ({ page }) => {
    await open(page, 'http://localhost:5001/');
    await tap(page, button(page, 'Try it as a guest'));
    await expect(says(page, 'Ahlan, Layla')).toBeVisible();
  });

  test('still starts when an ad blocker stops Sentry', async ({ page }) => {
    await page.route(/sentry/, (r) => (r.request().url().startsWith('http://localhost:5001') ? r.continue() : r.abort()));
    await open(page, 'http://localhost:5001/');
    await expect(button(page, 'Try it as a guest')).toBeVisible();
  });
});
