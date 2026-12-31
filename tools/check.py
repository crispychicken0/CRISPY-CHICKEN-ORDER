"""Automatic safety check run on every pull request. Local run: python3 tools/check.py"""
import asyncio, functools, http.server, pathlib, re, subprocess, sys, threading
from playwright.async_api import async_playwright

ROOT = pathlib.Path(__file__).resolve().parent.parent
PAGES = ["", "world.html", "locations/", "admin.html", "loyalty.html", "agent.html",
         "management.html", "reset-password.html", "unsubscribe.html"]
MAX_IMAGE_KB = 400
problems = []

files = subprocess.check_output(["git", "ls-files"], cwd=ROOT, text=True).split("\n")[:-1]
for f in files:
    path = ROOT / f
    if f.startswith("assets/") and re.search(r"\.(webp|jpe?g|png)$", f) and path.stat().st_size > MAX_IMAGE_KB * 1024:
        problems.append(f"{f}: image is larger than {MAX_IMAGE_KB} KB")
    if re.search(r"\.(html|js|json)$", f):
        text = path.read_text(encoding="utf-8", errors="ignore")
        if re.search(r"sb_secret_[A-Za-z0-9_]{8,}", text):
            problems.append(f"{f}: contains a Supabase SECRET key")
        for token in re.findall(r"eyJ[\w-]+\.(eyJ[\w-]+)\.[\w-]+", text):
            import base64
            if b'"service_role"' in base64.urlsafe_b64decode(token + "=" * (-len(token) % 4)):
                problems.append(f"{f}: contains a Supabase service_role key")


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


async def main():
    server = http.server.ThreadingHTTPServer(("localhost", 0), functools.partial(Quiet, directory=str(ROOT)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    base = f"http://localhost:{server.server_port}/"
    async with async_playwright() as p:
        browser = await p.chromium.launch()
        context = await browser.new_context(viewport={"width": 390, "height": 844}, service_workers="block")
        # Outside services are blocked so that the result depends only on this repository.
        await context.route(lambda url: not url.startswith(base), lambda route: route.abort())
        for name in PAGES:
            page = await context.new_page()
            # Errors caused by the blocked libraries are expected.
            page.on("pageerror", lambda e, n=name: None if re.search(r"\b(supabase|L) is not defined|reading 'createClient'", str(e))
                    else problems.append(f"{n or 'index.html'}: script error: {e}"))
            page.on("response", lambda r, n=name: problems.append(f"{n or 'index.html'}: missing file {r.url[len(base):]}")
                    if r.status >= 400 and not r.url.endswith("favicon.ico") else None)
            await page.goto(base + name)
            await page.wait_for_timeout(1200)
            if not name:
                # The menu must render, its category buttons must move the page, and add-to-cart must work.
                if await page.locator(".item").count() < 10:
                    problems.append("index.html: menu did not render")
                else:
                    tab = page.locator(".tabs .tab").nth(3)
                    await tab.click()
                    await page.wait_for_timeout(1500)
                    if "on" not in (await tab.get_attribute("class") or "").split():
                        problems.append("index.html: category buttons do nothing")
                    await page.locator('.item .add[onclick^="chg"]').first.click()
                    if not await page.evaluate("Object.keys(cart).length"):
                        problems.append("index.html: add to cart does not work")
                if await page.evaluate("document.documentElement.scrollWidth > innerWidth + 1"):
                    problems.append("index.html: page is wider than a phone screen")
            await page.close()
        await browser.close()
    server.shutdown()


asyncio.run(main())
for line in sorted(set(problems)):
    print("FAIL", line)
print("All checks passed" if not problems else f"{len(set(problems))} problem(s)")
sys.exit(1 if problems else 0)
