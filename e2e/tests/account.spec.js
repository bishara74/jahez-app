const fs = require('fs');
const path = require('path');
const {
  test, expect, open, guest, find, tap, button, says, type, addDish, anotherPerson,
} = require('../helpers');

const field = (page, name) => page.getByRole('textbox', { name });
const newEmail = () => `e2e-${Date.now()}-${Math.floor(Math.random() * 1e4)}@example.com`;

async function signUp(page, email, password = 'olive-tree-9') {
  await open(page);
  await find(page, button(page, 'Create account'));
  await type(page, field(page, 'Your name'), 'Sami Khoury');
  await type(page, field(page, 'Email'), email);
  await type(page, field(page, /Password/), password);
  await find(page, button(page, 'Create account'));
  await expect(says(page, 'Ahlan, Sami')).toBeVisible();
}

async function signIn(page, email, password) {
  await find(page, button(page, 'Sign in'));
  await type(page, field(page, 'Email'), email);
  await type(page, field(page, 'Password'), password);
  await find(page, button(page, 'Sign in'));
}

async function openAccount(page) {
  await find(page, button(page, /^Account/), { up: true });
  await expect(button(page, 'Sign out')).toBeVisible();
}

test('sign up, stay signed in after a reload, rename, change password, sign out and back in', async ({ page }) => {
  const email = newEmail();
  await signUp(page, email);
  await expect(button(page, /Green member 500 points/)).toBeVisible();

  await page.reload();
  await open(page);
  await expect(says(page, 'Ahlan, Sami')).toBeVisible();

  await openAccount(page);
  await expect(says(page, email)).toBeVisible();
  await tap(page, button(page, /^Your name/));
  await type(page, page.getByRole('textbox'), 'Sami Bannoura');
  await tap(page, button(page, 'Save'));
  await expect(says(page, 'Name updated')).toBeVisible();
  await expect(says(page, 'Sami Bannoura')).toBeVisible();

  await tap(page, button(page, 'Change password'));
  await type(page, field(page, 'Current password'), 'not-my-password');
  await type(page, field(page, /New password/), 'fig-tree-10');
  await tap(page, button(page, 'Save'));
  await expect(page.locator('body')).toContainText(/current password/i);
  await type(page, field(page, 'Current password'), 'olive-tree-9');
  await tap(page, button(page, 'Save'));
  await expect(says(page, /Password saved/)).toBeVisible();

  await tap(page, button(page, 'Sign out'));
  await signIn(page, email, 'olive-tree-9');
  await expect(says(page, /Wrong email or password/)).toBeVisible();
  await type(page, field(page, 'Password'), 'fig-tree-10');
  await find(page, button(page, 'Sign in'));
  await expect(says(page, 'Ahlan, Sami')).toBeVisible();
});

test('forgot password: the emailed link sets a new one, once', async ({ page }) => {
  const email = newEmail();
  await signUp(page, email);
  await openAccount(page);
  await tap(page, button(page, 'Sign out'));
  await find(page, button(page, 'Sign in'));
  await find(page, button(page, 'Forgot password?'));
  await type(page, field(page, 'Email'), email);
  await find(page, button(page, 'Send link'));
  await expect(says(page, /a reset link is on its way/)).toBeVisible();

  // Without a mail key the API writes the email to its log.
  const log = path.join(__dirname, '../.tmp/api.log');
  let link;
  await expect(() => {
    const mail = fs.readFileSync(log, 'utf8').split(`To ${email}`)[1];
    link = mail.match(/\S+\?reset=\S+/)[0];
  }).toPass({ timeout: 10_000 });

  await open(page, link);
  await expect(says(page, 'Choose a new password')).toBeVisible();
  await type(page, field(page, /New password/), 'short');
  await tap(page, button(page, 'Save and sign in'));
  await expect(page).toHaveURL(/reset=/);
  await type(page, field(page, /New password/), 'almond-tree-11');
  await tap(page, button(page, 'Save and sign in'));
  await expect(says(page, 'Ahlan, Sami')).toBeVisible();

  // The used link is gone from the address bar, so a reload opens the menu.
  await expect(page).not.toHaveURL(/reset=/);
  await page.reload();
  await open(page, page.url());
  await expect(says(page, 'Ahlan, Sami')).toBeVisible();

  // Opening the same email again says so, and lets you out.
  await open(page, link);
  await type(page, field(page, /New password/), 'another-tree-12');
  await tap(page, button(page, 'Save and sign in'));
  await expect(page.locator('body')).toContainText(/expired|already|no longer|not valid|isn't valid/i);
  await tap(page, button(page, 'Cancel'));
  await expect(says(page, 'Ahlan, Sami')).toBeVisible();
});

test('sign-up refuses bad input and an email that is taken', async ({ page }) => {
  const email = newEmail();
  await signUp(page, email);
  await openAccount(page);
  await tap(page, button(page, 'Sign out'));
  await find(page, button(page, 'Create account'));
  await type(page, field(page, 'Your name'), 'Someone');
  await type(page, field(page, 'Email'), 'not-an-email');
  await type(page, field(page, /Password/), 'short');
  await find(page, button(page, 'Create account'));
  await expect(says(page, 'Ahlan, Someone')).toHaveCount(0);
  await type(page, field(page, /Email/), email);
  await type(page, field(page, /Password/), 'long-enough-1');
  await find(page, button(page, 'Create account'));
  await expect(says(page, /already/i)).toBeVisible();
});

test('sign out of all devices ends the other browser too', async ({ page, browser }) => {
  const email = newEmail();
  await signUp(page, email);
  const other = await anotherPerson(browser, { viewport: { width: 420, height: 900 } });
  await open(other);
  await signIn(other, email, 'olive-tree-9');
  await expect(says(other, 'Ahlan, Sami')).toBeVisible();

  await openAccount(page);
  await tap(page, button(page, 'Sign out of all devices'));
  await expect(says(page, /This ends your session on every phone/)).toBeVisible();
  await find(page, button(page, 'Sign out').last());
  await expect(button(page, 'Try it as a guest')).toBeVisible();
  await open(other);
  await expect(button(other, 'Try it as a guest')).toBeVisible();
});

test('the next person on this device does not get the last one\'s bag', async ({ page }) => {
  await guest(page);
  await addDish(page, 'Mint Tea');
  await openAccount(page);
  await tap(page, button(page, 'Create my account'));
  await type(page, field(page, 'Your name'), 'Rana');
  await type(page, field(page, 'Email'), newEmail());
  await type(page, field(page, /Password/), 'olive-tree-9');
  await find(page, button(page, 'Create account'));
  await expect(says(page, 'Ahlan, Rana')).toBeVisible();
  await expect(button(page, /^View order/)).toHaveCount(0);
  await expect(button(page, /^Your order, 0 items/)).toBeVisible();
});
