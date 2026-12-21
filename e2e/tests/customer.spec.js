const {
  test, expect, guest, find, tap, button, chip, says, tab, type, reveal, addDish, openBag, placeOrder,
} = require('../helpers');

async function payByCard(page, number) {
  await find(page, button(page, /^Card/));
  await expect(page.getByRole('textbox', { name: 'Card number' })).toBeVisible();
  await find(page, button(page, 'Fill in a test card'));
  if (number) await type(page, page.getByRole('textbox', { name: 'Card number' }), number);
  await find(page, button(page, 'Save card'));
  await expect(page.getByRole('textbox', { name: 'Card number' })).toHaveCount(0);
}

async function applyCode(page, code) {
  await find(page, button(page, 'Add a promo code'));
  await type(page, page.getByRole('textbox', { name: 'Enter a code' }), code);
  await find(page, button(page, 'Apply'));
}

test('pickup: points at checkout, live status, collecting, earning and rating', async ({ page }) => {
  await guest(page);
  await expect(button(page, /Silver member 1700 points/)).toBeVisible();
  await addDish(page, 'Musakhan Roll');
  await openBag(page);
  await tap(page, button(page, 'Increase'));
  await expect(button(page, 'Place order ₪56')).toBeVisible();
  await find(page, chip(page, 'Ramallah Center'));

  // Points: each nudge of the slider is 100 points, worth ₪1.
  const slider = page.getByRole('slider');
  for (const earned of [550, 540, 530]) {
    const box = await reveal(page, slider);
    await page.mouse.click(box.x + box.width - 12, box.y + box.height / 2);
    await expect(says(page, `You'll earn ${earned} points when you pick it up`)).toBeVisible();
  }

  const id = await placeOrder(page);
  await expect(says(page, /Ramallah Center/)).toBeVisible();
  await expect(says(page, /₪53 to pay at the counter/)).toBeVisible();
  await expect(says(page, "It's being made fresh right now.")).toBeVisible();
  await expect(button(page, 'Cancel order')).toHaveCount(0);
  await find(page, button(page, "I've picked it up"));
  await expect(says(page, /\+530 points/)).toBeVisible();
  await tap(page, button(page, 'Close'));
  await expect(says(page, /Paid in cash/)).toBeVisible();

  await find(page, button(page, '4 stars'));
  await type(page, page.getByRole('textbox', { name: /Anything the kitchen should know/ }), 'Lovely bread');
  await find(page, button(page, 'Send rating'));
  await expect(says(page, 'Thanks for rating this order.')).toBeVisible();

  await tap(page, button(page, 'Back'));
  await expect(button(page, /1930 points/)).toBeVisible(); // 1700 - 300 + 530
  await tap(page, tab(page, /Orders/));
  await expect(button(page, new RegExp(`Order ${id}.*Picked up`))).toBeVisible();
});

test('delivery: card and promo, driver on the map, points on arrival, inbox', async ({ page }) => {
  await guest(page);
  await addDish(page, 'Maqluba Bowl');
  await openBag(page);
  await tap(page, button(page, 'Delivery'));
  await find(page, button(page, /^Work/));
  await expect(says(page, 'Made at Beit Jala Old Town, the nearest branch')).toBeVisible();
  await payByCard(page);
  await expect(says(page, /Visa •••• 4242/)).toBeVisible();
  await applyCode(page, 'freedelivery');
  await expect(says(page, /Free delivery on any order/)).toBeVisible();
  await reveal(page, button(page, 'Place order ₪34'));

  const id = await placeOrder(page);
  await expect(says(page, /Beit Jala Old Town → Work/)).toBeVisible();
  await expect(says(page, /Waiting for a driver|Your food is packed/)).toBeVisible();
  await expect(says(page, /On the way/)).toBeVisible();
  await expect(says(page, /Your driver/)).toBeVisible({ timeout: 30_000 });
  await expect(says(page, /\+340 points/)).toBeVisible({ timeout: 40_000 });
  await tap(page, button(page, 'Close'));
  await reveal(page, says(page, /Paid with Visa •••• 4242/));

  await tap(page, button(page, 'Back'));
  await find(page, button(page, /^Notifications, \d unread/), { up: true });
  for (const note of [`Order ${id} is being prepared`, `Order ${id} is on the way`, 'Enjoy your order', 'Ahlan Layla!']) {
    await expect(says(page, new RegExp(note))).toBeVisible();
  }
  await tap(page, button(page, /Enjoy your order/));
  await expect(says(page, new RegExp(`Order ${id}`))).toBeVisible();
  await tap(page, button(page, 'Back'));
  await expect(button(page, 'Notifications')).toBeVisible(); // nothing unread any more
});

test('a declined card places no order and keeps the bag; cash then works', async ({ page }) => {
  await guest(page);
  await addDish(page, 'Falafel Plate');
  await openBag(page);
  await payByCard(page, '4000000000000002');
  await find(page, button(page, /^Place order/));
  await expect(says(page, /declined/i)).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Your order' })).toBeVisible();
  await find(page, button(page, /^Cash/), { up: true });
  await placeOrder(page);
  await expect(says(page, /₪22 to pay at the counter/)).toBeVisible();
});

test('cancelling gives back the points and the card payment', async ({ page }) => {
  await guest(page);
  await addDish(page, 'Falafel Plate');
  await openBag(page);
  await payByCard(page);
  const box = await reveal(page, page.getByRole('slider'));
  await page.mouse.click(box.x + box.width - 12, box.y + box.height / 2);
  await placeOrder(page);
  await tap(page, button(page, 'Cancel order'));
  await expect(says(page, /This order was cancelled/)).toBeVisible();
  await expect(says(page, /Refunded to Visa •••• 4242/)).toBeVisible();
  await tap(page, button(page, 'Back'));
  await expect(button(page, /Silver member 1700 points 900 points to Gold member/)).toBeVisible();
});

test('promo codes: applied, checked again as the bag changes, refused with a reason', async ({ page }) => {
  await guest(page);
  await addDish(page, 'Falafel Plate');
  await openBag(page);
  await applyCode(page, 'NOTACODE');
  await expect(page.locator('body')).toContainText(/That code isn't valid/);
  await find(page, chip(page, 'BEITJALA5')); // needs ₪40
  await expect(says(page, /₪40/)).toBeVisible();
  await find(page, chip(page, 'AHLAN15'));
  await expect(says(page, /15% off your first order/)).toBeVisible();
  await reveal(page, button(page, 'Place order ₪18.70'));
  await find(page, button(page, 'Increase'), { up: true });
  await reveal(page, button(page, 'Place order ₪37.40'));
  await find(page, button(page, 'Remove code'), { up: true });
  await reveal(page, button(page, 'Place order ₪44'));
});

test('the card form explains what is wrong', async ({ page }) => {
  await guest(page);
  await addDish(page, 'Mint Tea');
  await openBag(page);
  await find(page, button(page, /^Card/));
  await type(page, page.getByRole('textbox', { name: 'Card number' }), '4242424242424241');
  await type(page, page.getByRole('textbox', { name: 'MM/YY' }), '0120');
  await find(page, button(page, 'Save card'));
  for (const m of ['Check the card number', 'Check the expiry date', 'Check the security code']) {
    await expect(says(page, new RegExp(m))).toBeVisible();
  }
});

test('rewards: redeeming spends points and shows in the history', async ({ page }) => {
  await guest(page);
  await tap(page, tab(page, /Rewards/));
  await expect(says(page, /300 more/)).toBeVisible(); // Free Main Dish costs 2000
  await find(page, button(page, 'Redeem').first());
  await expect(says(page, /Redeemed: Free Arabic Coffee/)).toBeVisible();
  await reveal(page, says(page, /−400/));
  await tap(page, tab(page, /Menu/));
  await expect(button(page, /1300 points/)).toBeVisible();
});

test('menu: brands, categories, search in both languages, filters and a dish page', async ({ page }) => {
  await guest(page);
  await tap(page, button(page, 'Zaytoun Café'));
  await find(page, chip(page, 'Tea'));
  await reveal(page, page.getByRole('group', { name: /Rated .* Mint Tea/ }));
  const search = page.getByRole('textbox', { name: 'Search dishes and drinks' });
  await reveal(page, search, { up: true });
  await type(page, search, 'مقلوبة');
  await expect(says(page, '1 dish')).toBeVisible();
  await type(page, search, 'pizza');
  await expect(says(page, 'Nothing matches that.')).toBeVisible();
  await tap(page, button(page, 'Clear search and filters'));
  await find(page, button(page, 'Taboon House'), { up: true });
  await find(page, chip(page, 'Under ₪15'));
  await expect(says(page, '2 dishes')).toBeVisible();
  await find(page, page.getByRole('button', { name: /Lentil Soup/ }).or(page.getByRole('group', { name: /Lentil Soup/ })));
  await expect(button(page, /^Add to order/)).toBeVisible();
  await tap(page, button(page, 'Increase'));
  await tap(page, button(page, /^Add to order.*₪28/));
  await expect(button(page, /^View order 2 items ₪28/)).toBeVisible();
});

test('the assistant suggests real dishes and fills the bag', async ({ page }) => {
  await guest(page);
  await tap(page, page.getByRole('group', { name: /Ask Jahez/ }));
  await find(page, chip(page, 'lunch for 2 under ₪70'));
  const add = button(page, /^Add to bag/);
  await expect(add).toBeVisible();
  const total = Number((await add.textContent()).match(/₪([\d.]+)/)[1]);
  expect(total).toBeLessThanOrEqual(70);
  await tap(page, add);
  await expect(button(page, 'Added to your bag')).toBeVisible();
  await type(page, page.getByRole('textbox'), 'something sweet under ₪20');
  await page.keyboard.press('Enter');
  await expect(add).toBeVisible();
  await tap(page, button(page, 'Close'));
  await expect(button(page, new RegExp(`^View order .*₪${total}`))).toBeVisible();
});

test('Arabic: the whole order flow, right to left', async ({ page }) => {
  await guest(page);
  await tap(page, button(page, 'العربية'));
  await expect(button(page, 'بيت الطابون')).toBeVisible();
  const right = await button(page, 'بيت الطابون').boundingBox();
  const left = await button(page, 'مقهى زيتون').boundingBox();
  expect(right.x).toBeGreaterThan(left.x);

  await type(page, page.getByRole('textbox', { name: 'ابحث عن طبق أو مشروب' }), 'فلافل');
  await find(page, page.getByRole('button', { name: 'أضف', exact: true }));
  await tap(page, button(page, /^عرض الطلب/));
  await tap(page, button(page, 'توصيل'));
  await find(page, button(page, /^البيت/));
  await find(page, button(page, /^أرسل الطلب/));
  await expect(says(page, /J-\d+/)).toBeVisible();
  await expect(says(page, /فلافل/)).toBeVisible();
  // Nothing on the screen fell back to English.
  const text = await page.locator('flt-semantics-host').innerText();
  expect(text.replace(/J-\d+/g, '')).not.toMatch(/[A-Za-z]{3,}/);
});
