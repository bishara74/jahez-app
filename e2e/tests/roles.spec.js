const {
  test, expect, demo, guest, find, tap, button, says, tab, reveal, addDish, openBag, placeOrder, anotherPerson,
} = require('../helpers');

/** One order's card on the board. */
const card = (staff, id) => staff.getByRole('img', { name: new RegExp(id) }).or(staff.getByText(new RegExp(id))).first();

/** Presses a button on that card. Columns list the newest order first, so it is the first such button. */
async function press(staff, id, name) {
  await expect(card(staff, id)).toBeVisible();
  await tap(staff, button(staff, name));
}

test('staff take a pickup order through the kitchen while the customer watches', async ({ page, browser }) => {
  const staff = await anotherPerson(browser);
  await demo(staff, 'Branch staff');
  await expect(says(staff, /Kitchen/)).toBeVisible();

  await guest(page);
  await addDish(page, 'Lentil Soup');
  await openBag(page);
  const id = await placeOrder(page);

  await press(staff, id, 'Accept');
  await expect(says(page, "It's being made fresh right now.")).toBeVisible();
  // The kitchen has it now, so the demo timer leaves it alone.
  await page.waitForTimeout(8_000);
  await expect(says(page, "It's being made fresh right now.")).toBeVisible();
  await press(staff, id, 'Mark ready');
  await expect(says(page, /Head to the counter/)).toBeVisible();
  await expect(says(staff, /Waiting for the customer/)).toBeVisible();
  await find(page, button(page, "I've picked it up"));
  await expect(staff.getByRole('img', { name: new RegExp(`${id}.*Paid`) }).or(staff.getByText(/Paid/)).first()).toBeVisible();
});

test('staff reject an order and the customer hears about it', async ({ page, browser }) => {
  const staff = await anotherPerson(browser);
  await demo(staff, 'Branch staff');
  await expect(says(staff, /Kitchen/)).toBeVisible();
  await guest(page);
  await addDish(page, 'Lentil Soup');
  await openBag(page);
  const id = await placeOrder(page);
  await press(staff, id, 'Reject');
  await expect(says(page, /This order was cancelled/)).toBeVisible();
});

test('a dish staff switch off is sold out for customers until it is back', async ({ page, browser }) => {
  const staff = await anotherPerson(browser);
  await demo(staff, 'Branch staff');
  await tap(staff, button(staff, 'Menu'));
  const flip = staff.getByRole('switch', { name: /Hummus Fatteh/ });
  await find(staff, flip);
  await expect(staff.getByRole('switch', { name: /Hummus Fatteh.*Sold out/ })).toBeVisible();

  await guest(page);
  const dish = page.getByRole('button', { name: /Hummus Fatteh/ }).or(page.getByRole('group', { name: /Hummus Fatteh/ }));
  await reveal(page, dish);
  await expect(
    page.getByRole('button', { name: /Sold out.*Hummus Fatteh/ }).or(page.getByRole('group', { name: /Sold out.*Hummus Fatteh/ })),
  ).toBeVisible();
  await expect(button(page, 'Sold out')).toBeDisabled();

  await find(staff, flip);
  await expect(staff.getByRole('switch', { name: /Hummus Fatteh.*Available/ })).toBeVisible();
});

test('a driver takes a delivery, shares their location and collects cash', async ({ page, browser }) => {
  const staff = await anotherPerson(browser);
  await demo(staff, 'Branch staff');
  await expect(says(staff, /Kitchen/)).toBeVisible();
  const driver = await anotherPerson(browser, {
    viewport: { width: 420, height: 900 },
    permissions: ['geolocation'],
    geolocation: { latitude: 31.7142, longitude: 35.1899 },
  });
  await demo(driver, 'Driver');
  await expect(says(driver, /No deliveries waiting|Ready for pickup at the branch/)).toBeVisible();

  await guest(page);
  await addDish(page, 'Falafel Plate');
  await openBag(page);
  await tap(page, button(page, 'Delivery'));
  await find(page, button(page, /^Family/));
  const id = await placeOrder(page);
  await press(staff, id, 'Accept');
  await press(staff, id, 'Mark ready');

  await expect(says(driver, new RegExp(id))).toBeVisible();
  await find(driver, button(driver, 'Take this delivery'));
  await expect(says(driver, 'To Family')).toBeVisible();
  await expect(says(page, /Your driver/)).toBeVisible();
  await find(driver, driver.getByRole('switch', { name: /Share my live location/ }));
  await expect(driver.getByRole('switch', { name: /Sharing your location with the customer/ })).toBeVisible();
  await reveal(driver, says(driver, /Collect ₪30 in cash/));
  await find(driver, button(driver, 'Mark delivered'));
  await expect(says(driver, 'Delivered. Nice work!')).toBeVisible();
  await expect(says(page, /\+220 points/)).toBeVisible();
  await tap(page, button(page, 'Close'));
  await reveal(page, says(page, /Paid in cash/));
});

test('a manager watches a new order reach the numbers, and can open the kitchen', async ({ page, browser }) => {
  const manager = await anotherPerson(browser);
  await demo(manager, 'Manager');
  await expect(says(manager, /Sample data/)).toBeVisible();
  await expect(says(manager, /Up \d+% on|Down \d+% on|Level with/)).toBeVisible();
  const orders = async () => {
    const box = says(manager, /^Orders\s+[\d,]+/);
    const text = (await box.getAttribute('aria-label')) ?? (await box.textContent());
    return Number(text.match(/Orders\s+([\d,]+)/)[1].replace(',', ''));
  };
  const before = await orders();

  await guest(page);
  await addDish(page, 'Lentil Soup');
  await openBag(page);
  const id = await placeOrder(page);
  // The sample day may add an order of its own meanwhile, so at least one more.
  await expect.poll(orders).toBeGreaterThan(before);

  await tap(manager, button(manager, '7 days'));
  await expect(says(manager, /on the 7 days before|Level with the 7 days/)).toBeVisible();
  await reveal(manager, says(manager, 'Top dishes'));
  await reveal(manager, says(manager, /Nine in ten arrive within \d+ min/));

  await tap(manager, tab(manager, 'Kitchen'));
  await expect(card(manager, id)).toBeVisible();
});
