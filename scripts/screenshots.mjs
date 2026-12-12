import { mkdir } from 'node:fs/promises';
import { chromium } from '@playwright/test';

try { process.loadEnvFile(); } catch (error) { if (error.code !== 'ENOENT') throw error; }
await mkdir('docs/screenshots', { recursive: true });
const origin = process.env.RELAY_TEST_URL ?? 'http://127.0.0.1:4207';
const browser = await chromium.launch();
try {
  const desktop = await browser.newPage({ viewport: { width: 1440, height: 970 } });
  await desktop.goto(origin + '/en');
  await ready(desktop, 'Connected');
  await desktop.screenshot({ path: 'docs/screenshots/audience-en.png', fullPage: true });

  const mobile = await browser.newPage({ viewport: { width: 390, height: 844 }, isMobile: true, hasTouch: true });
  await mobile.goto(origin + '/tr');
  await ready(mobile, 'Bağlı');
  await mobile.screenshot({ path: 'docs/screenshots/audience-tr.png', fullPage: true });

  await desktop.goto(origin + '/en/operator');
  await desktop.getByLabel('Username').fill('aylin');
  await desktop.getByLabel('Password').fill(process.env.AYLIN_PASSWORD ?? '');
  await desktop.getByRole('button', { name: 'Sign in', exact: true }).click();
  await ready(desktop, 'Connected');
  await desktop.screenshot({ path: 'docs/screenshots/operator-en.png', fullPage: true });
} finally { await browser.close(); }

async function ready(page, status) {
  await page.getByText(status, { exact: true }).waitFor();
  await page.evaluate(async () => {
    await document.fonts.ready;
    await document.querySelector('.event-photo img')?.decode();
  });
}
