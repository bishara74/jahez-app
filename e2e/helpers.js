const base = require('@playwright/test');
const { expect } = base;

const API = 'http://localhost:8080';
let visitors = Date.now() % 250;

/** Each visitor gets an address of their own, so the API's per-address limits don't add up across tests. */
async function visitor(context) {
  const ip = `10.${++visitors % 250}.${Math.floor(Math.random() * 250)}.${Math.floor(Math.random() * 250)}`;
  await context.route(`${API}/**`, (r) => r.continue({ headers: { ...r.request().headers(), 'x-forwarded-for': ip } }));
}

/** Flutter paints to a canvas; the semantics tree it builds for screen readers is what these tests read. */
async function open(page, url = '/') {
  await page.goto(url);
  await page.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 45_000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
}

/** Brings [target] on screen with the mouse wheel (lists build their children as you scroll) and returns its box. */
async function reveal(page, target, { up = false } = {}) {
  const view = page.viewportSize();
  let last;
  let stuck = 0;
  let before;
  for (let i = 0; i < 40 && stuck < 6; i++) {
    const box = (await target.count()) ? await target.first().boundingBox() : null;
    // Pinned to an edge (a tab, the Place order bar) or already at the end of the list: scrolling won't move it.
    stuck = box && before && Math.abs(before.y - box.y) < 1 && Math.abs(before.x - box.x) < 1 ? stuck + 1 : 0;
    before = box;
    const x = box && box.x + box.width / 2;
    const y = box && box.y + box.height / 2;
    const sideways = box && y > 0 && y < view.height && (x < 20 || x > view.width - 20);
    if (box && box.width > 0 && !sideways && y > 70 && y < view.height - 90) {
      // Wait until it has stopped moving (page transitions, sheets sliding in).
      if (last && Math.abs(last.y - box.y) < 1 && Math.abs(last.x - box.x) < 1) return box;
      last = box;
    } else {
      last = undefined;
      if (sideways) {
        await page.mouse.move(view.width / 2, y);
        await page.mouse.wheel(x < 20 ? -150 : 150, 0);
      } else {
        await page.mouse.move(view.width / 2, view.height / 2);
        await page.mouse.wheel(0, box ? (y <= 70 ? -200 : 200) : up ? -300 : 300);
      }
    }
    await page.waitForTimeout(120);
  }
  // Things pinned to the edges (tabs, bars) can't scroll further in.
  await expect(target.first()).toBeVisible();
  return target.first().boundingBox();
}

/** Taps the middle of [target] like a finger would. */
async function tap(page, target) {
  await expect(target.first()).toBeAttached();
  const box = await target.first().boundingBox();
  await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
}

/** Scrolls to [target], then taps it. */
async function find(page, target, options) {
  const box = await reveal(page, target, options);
  await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
}

const button = (page, name) => page.getByRole('button', typeof name === 'string' ? { name, exact: true } : { name });
/** Flutter's chips reach the browser as checkboxes, even the ones that only do something when tapped. */
const chip = (page, name) => page.getByRole('checkbox', { name, exact: true });
/** Text on screen, whether Flutter exposes it as text or as the label of a group. */
const says = (page, text) => page.getByText(text).or(page.getByRole('group', { name: text })).or(page.getByRole('img', { name: text })).first();
const tab = (page, name) => page.getByRole('tab', { name });

/** Types into [field], replacing what is there, and checks that it arrived. */
async function type(page, field, text) {
  const plain = (v) => v.replace(/[\s/]/g, ''); // card numbers and dates get spaces and slashes as you type
  await find(page, field);
  let input = field.first();
  try {
    await expect(field.first()).toBeFocused({ timeout: 3_000 });
  } catch {
    // If Flutter focused the field before the semantics tree was switched on (a slow machine and an autofocused
    // field), its hidden editing input keeps the focus. The keys reach the same field through it.
    input = page.locator('input.transparentTextEditing, textarea.transparentTextEditing').first();
    await expect(input).toBeFocused();
  }
  const element = await input.elementHandle(); // the label, and so [field], can change while typing
  await page.keyboard.press('ControlOrMeta+a');
  await page.keyboard.type(text, { delay: 15 });
  await expect.poll(async () => plain(await element.inputValue())).toBe(plain(text));
}

/** One tap into the kitchen ('Branch staff') or the driver's app ('Driver'). */
async function demo(page, role) {
  await open(page);
  await find(page, chip(page, role));
}

async function guest(page) {
  await open(page);
  await find(page, button(page, 'Try it as a guest'));
  await expect(page.getByText('Ahlan, Layla')).toBeVisible();
}

/** A second person with a browser of their own. */
async function anotherPerson(browser, options = {}) {
  const context = await browser.newContext({ baseURL: 'http://localhost:5000', viewport: { width: 1280, height: 900 }, ...options });
  await visitor(context);
  return context.newPage();
}

/** Searches the menu for a dish and adds it. */
async function addDish(page, name) {
  const search = page.getByRole('textbox', { name: 'Search dishes and drinks' });
  await reveal(page, search);
  await type(page, search, name);
  await expect(page.getByText('1 dish', { exact: true })).toBeVisible();
  const card = page.getByRole('group', { name: new RegExp(name) }).filter({ has: button(page, 'Add') });
  await find(page, card.getByRole('button', { name: 'Add', exact: true }));
  await expect(button(page, /^View order/)).toBeVisible();
}

const openBag = async (page) => {
  await tap(page, button(page, /^View order/));
  await expect(page.getByRole('heading', { name: 'Your order' })).toBeVisible();
};

/** Places the order in the open bag and returns its number, such as J-1044. */
async function placeOrder(page) {
  await find(page, button(page, /^Place order/));
  const title = page.getByText(/Order J-\d+/).first();
  await expect(title).toBeVisible();
  return (await title.textContent()).match(/J-\d+/)[0];
}

const test = base.test.extend({
  page: async ({ page, context }, use) => {
    const errors = [];
    page.on('pageerror', (e) => errors.push(String(e)));
    await visitor(context);
    await use(page);
    expect(errors, 'uncaught errors in the page').toEqual([]);
  },
});

module.exports = { API, test, expect, open, reveal, tap, find, button, chip, says, tab, type, demo, guest, anotherPerson, addDish, openBag, placeOrder };
