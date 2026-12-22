// Fotografa logo.html, letras.html e icone.html com fundo transparente (precisa do Playwright).
const {chromium} = require('playwright');
(async () => {
  const b = await chromium.launch();
  for (const [nome, w, h] of [['logo', 1400, 1120], ['letras', 1400, 440], ['icone', 1024, 1024]]) {
    const p = await b.newPage({viewport: {width: w, height: h}});
    await p.goto('file://' + __dirname + '/' + nome + '.html');
    await p.evaluate(() => document.fonts.ready);
    await p.waitForTimeout(400);
    await p.screenshot({path: __dirname + '/' + nome + '.png', omitBackground: true});
  }
  await b.close();
})();
