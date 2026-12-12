import { randomUUID } from 'node:crypto';
import AxeBuilder from '@axe-core/playwright';
import { expect, test } from '@playwright/test';

async function signIn(page, user) {
  await page.goto('/en/operator');
  await page.getByLabel('Username').fill(user);
  await page.getByLabel('Password').fill(process.env[user.toUpperCase() + '_PASSWORD'] ?? '');
  await page.getByRole('button', { name: 'Sign in', exact: true }).click();
  await expect(page.getByRole('heading', { name: 'Operator console' })).toBeVisible();
  await connected(page);
}

function connected(page) {
  return expect(page.getByText('Connected', { exact: true })).toBeVisible();
}

async function publish(page, text, name) {
  await page.getByLabel('Speaker').fill(name);
  await page.getByLabel('Caption text').fill(text);
  await page.getByRole('button', { name: 'Publish caption' }).click();
  await expect(page.locator('.current-caption')).toHaveText(text);
}

test('viewers catch up after disconnecting and handoff preserves ordering', async ({ browser, page }) => {
  let transport;
  let suspended = false;
  await page.routeWebSocket(/\/live\/websocket/, (socket) => {
    if (suspended) {
      socket.close({ code: 1012, reason: 'Test network interruption' });
    } else {
      socket.connectToServer();
      transport = socket;
    }
  });
  await page.goto('/en');
  await connected(page);

  const senderContext = await browser.newContext();
  const peerContext = await browser.newContext();
  try {
    const sender = await senderContext.newPage();
    const peer = await peerContext.newPage();
    await signIn(sender, 'aylin');
    await signIn(peer, 'emre');

    if (await peer.getByRole('button', { name: 'Release control' }).isVisible()) {
      await peer.getByRole('button', { name: 'Release control' }).click();
      await expect(sender.getByRole('button', { name: 'Take control' })).toBeVisible();
    }
    if (await sender.getByRole('button', { name: 'Take control' }).isVisible()) {
      await sender.getByRole('button', { name: 'Take control' }).click();
    }
    if (await sender.getByRole('button', { name: 'Cancel handoff' }).isVisible()) {
      await sender.getByRole('button', { name: 'Cancel handoff' }).click();
    }
    await expect(sender.getByRole('button', { name: 'Publish caption' })).toBeVisible();
    await expect(peer.getByRole('button', { name: 'Publish caption' })).toHaveCount(0);

    const stamp = randomUUID().slice(0, 8);
    const first = 'Welcome to the relay ' + stamp;
    const missed = 'Caption recorded while the viewer was away ' + stamp;
    const after = 'Emre continues the session ' + stamp;
    await publish(sender, first, 'Aylin');
    await expect(page.locator('.current-caption')).toHaveText(first);

    suspended = true;
    await transport.close({ code: 1012, reason: 'Test network interruption' });
    await expect(page.getByText('Reconnecting', { exact: true })).toBeVisible();
    await publish(sender, missed, 'Aylin');
    await expect(page.locator('.current-caption')).toHaveText(first);

    await sender.getByRole('button', { name: 'Offer handoff' }).click();
    await peer.getByRole('button', { name: 'Accept handoff' }).click();
    await expect(sender.getByRole('button', { name: 'Publish caption' })).toHaveCount(0);
    await publish(peer, after, 'Emre');

    suspended = false;
    await connected(page);
    await expect(page.locator('.current-caption')).toHaveText(after);
    const rows = page.locator('.cue');
    await expect(rows.nth(0)).toContainText(after);
    await expect(rows.nth(1)).toContainText(missed);
    await expect(rows.nth(2)).toContainText(first);
    const download = await page.request.get('/en/transcript');
    expect(download.ok()).toBe(true);
    const text = await download.text();
    expect(text.indexOf(first)).toBeLessThan(text.indexOf(missed));
    expect(text.indexOf(missed)).toBeLessThan(text.indexOf(after));

    await peer.getByRole('button', { name: 'Offer handoff' }).click();
    await sender.getByRole('button', { name: 'Accept handoff' }).click();
    await expect(sender.getByRole('button', { name: 'Publish caption' })).toBeVisible();
  } finally {
    await senderContext.close();
    await peerContext.close();
  }
});

test('Turkish audience supports mobile, keyboard navigation and readable caption sizing', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto('/en');
  await connected(page);
  await page.keyboard.press('Tab');
  await expect(page.getByRole('link', { name: 'Skip to content' })).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(page.getByRole('main')).toBeFocused();
  await page.getByRole('link', { name: /Türkçe/ }).click();
  await expect(page.locator('html')).toHaveAttribute('lang', 'tr');
  await expect(page.getByRole('heading', { name: 'Canlı altyazı' })).toBeVisible();
  await expect(page.locator('.current-caption')).toContainText('uyum sağlar.');
  const size = page.getByRole('button', { name: 'Yazı boyutunu büyüt' });
  const initial = await page.locator('.current-caption').evaluate((element) => parseFloat(getComputedStyle(element).fontSize));
  await size.click();
  await expect(size).toHaveAttribute('aria-pressed', 'true');
  expect(await page.locator('.current-caption').evaluate((element) => parseFloat(getComputedStyle(element).fontSize))).toBeGreaterThan(initial);
  await page.reload();
  await expect(size).toHaveAttribute('aria-pressed', 'true');
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  const audit = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa']).analyze();
  expect(audit.violations).toEqual([]);
});

test('operator sign-in and sign-out keep the console private', async ({ page }) => {
  await page.goto('/en/operator');
  await expect(page.getByRole('heading', { name: 'Operator sign-in' })).toBeVisible();
  await page.getByLabel('Username').fill('aylin');
  await page.getByLabel('Password').fill('incorrect-password');
  await page.getByRole('button', { name: 'Sign in', exact: true }).click();
  await expect(page.getByRole('alert')).toContainText('Check your username and password.');
  await page.getByLabel('Username').fill('aylin');
  await page.getByLabel('Password').fill(process.env.AYLIN_PASSWORD ?? '');
  await page.getByRole('button', { name: 'Sign in', exact: true }).click();
  await connected(page);
  await page.getByRole('button', { name: 'Sign out', exact: true }).click();
  await expect(page.getByRole('heading', { name: 'Design Assembly' })).toBeVisible();
  await page.goto('/en/operator');
  await expect(page.getByRole('heading', { name: 'Operator sign-in' })).toBeVisible();
});
