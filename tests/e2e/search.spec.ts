import { expect, test } from "@playwright/test";

test("search page lists enriched contacts for a company query", async ({ page }) => {
  await page.goto("/");
  await page.getByLabel("Search", { exact: true }).fill("Northwind");
  await page.getByRole("button", { name: "Search" }).click();

  const rows = page.getByRole("table", { name: "results" }).locator("tbody tr");
  await expect(rows.first()).toContainText("Northwind Analytics");
  await expect(page.getByText(/\d+ contacts, \d+ ms in Elasticsearch/)).toBeVisible();
  expect(await rows.count()).toBeGreaterThan(0);
});
