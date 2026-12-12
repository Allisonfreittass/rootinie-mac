#!/usr/bin/env python3
"""Gera landing/index.html (pt-BR) e landing/en/index.html a partir de um único modelo.

Uso: python3 tools/build_landing.py
Depois publique com: npx wrangler pages deploy landing --project-name rootinie
"""
import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "landing"
RELEASES = "https://github.com/Allisonfreittass/rootinie-mac/releases/latest/download/Rootinie-macOS.zip"
COFFEE = "https://buymeacoffee.com/allisonfreittass"
GITHUB = "https://github.com/Allisonfreittass/rootinie-mac"

APPLE = ('<svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="M16.4 12.6c0-2.4 2-3.5 2-3.6-1.1-1.6-2.8-1.8-3.4-1.8-1.4-.1-2.8.9-3.5.9-.7 0-1.8-.9-3-.8-1.6 0-3 .9-3.8 2.3-1.6 2.8-.4 6.9 1.2 9.1.8 1.1 1.7 2.3 2.8 2.3 1.1 0 1.6-.7 3-.7s1.8.7 3 .7c1.2 0 2-1.1 2.8-2.2.9-1.3 1.2-2.5 1.3-2.6-.1 0-2.4-.9-2.4-3.6zM14.1 5.6c.6-.8 1.1-1.8.9-2.9-.9 0-2 .6-2.7 1.4-.6.7-1.1 1.8-1 2.8 1.1.1 2.1-.5 2.8-1.3z"/></svg>')
SPARK = '<svg class="spark" viewBox="0 0 24 24" style="{style}" aria-hidden="true"><path d="M12 1c.6 5.6 4.4 9.4 10 10-5.6.6-9.4 4.4-10 10-.6-5.6-4.4-9.4-10-10C7.6 10.4 11.4 6.6 12 1z" fill="currentColor" stroke="#2b2622" stroke-width="1.5"/></svg>'

PT = dict(
    lang="pt-BR", prefix="", other="/en/", other_label="EN", this_label="PT",
    title="Rootinie — uma capivara que cuida de você enquanto você trabalha",
    description="App de barra de menu para Mac que lembra de água, de descansar os olhos e de respirar, abre e fecha o seu dia e respeita o seu foco. Gratuito e sem conta.",
    nav_how="Como funciona", nav_capi="A capi", nav_faq="Perguntas", download="Baixar para Mac",
    hero_pill="🍃 App de barra de menu para Mac · gratuito",
    hero_title="Uma capivara que cuida de você enquanto você trabalha.",
    hero_text="O Rootinie lembra de água, de descansar os olhos e de respirar, abre e fecha o seu dia e segura os lembretes quando você precisa focar. Tudo com a calma de quem passa o dia no ofurô.",
    hero_more="Ver como funciona", hero_note="macOS 15 ou mais recente · sem conta · seus dados ficam no seu Mac",
    m_date="Sábado, 12 de dezembro", m_greet="Bom dia, Ali", m_streak="🔥 6 dias seguidos", m_focus="Foco de hoje",
    m_task="Terminar a tela de insights", m_start="▶ Iniciar foco · 1 h 30 min", m_breaks="Pausas",
    m_cups="copos", m_eyes="sem descanso", m_breath="respirações",
    n_title="A capi já está no ofurô", n_body="1 h 30 min sem água. Levante, encha o copo e volte.", n_now="Rootinie · agora",
    strip=["💧 Água", "👀 Olhos", "🍃 Respiração", "☀️ Bom dia", "🎧 Modo foco", "🌙 Fim do dia", "📔 Diário"],
    day_title="Um dia com a capi", day_text="Ela não cobra produtividade. Só aparece na hora certa.",
    day=[("9h", "Bom dia", "Abre sozinha no começo do dia, com o recado que você deixou ontem e a tarefa mais importante de hoje.", "sentada", "var(--honey-soft)"),
         ("10h", "Modo foco", "A capi coloca o fone e segura os lembretes. O tempo restante fica na barra de menu.", "focada", "var(--moss-soft)"),
         ("Ao longo do dia", "Pausas", "Água, olhos e respiração em janelinhas guiadas de 20 segundos a 1 minuto.", "pausa", "var(--water-soft)"),
         ("18h", "Fim do dia", "Como foi, um desabafo e um recado para amanhã. Depois a capi vai dormir.", "dormindo", "var(--night)")],
    f1_title="Pausas que dá vontade de fazer",
    f1_text="Em vez de um alerta seco, uma janelinha guiada: copos que enchem, um círculo para respirar junto e 20 segundos olhando pela janela.",
    f1_list=["Respiração guiada no ritmo 4-4-6", "Regra 20-20-20 para os olhos", "Meta de água do seu jeito"],
    f1_mock_title="Hora da água", f1_mock_text="A capi já está no ofurô.", f1_mock_count="de 8 copos", f1_mock_btn="Bebi um copo ✓",
    f2_title="Lembretes que respeitam o seu foco",
    f2_text="O Rootinie percebe quando você se afasta do Mac, quando está em modo foco e quando o expediente acabou. Nessas horas, ele fica quieto.",
    f2_list=["Pausa sozinho quando você sai", "Silêncio total no modo foco", "Só em dias e horários de trabalho"],
    f2_mode="Modo foco", f2_left="Termina às 11:30", f2_on="Focando em", f2_hint="A capi está segurando os lembretes.",
    f3_title="Uma semana que se explica",
    f3_text="O diário guarda o humor e os recados de cada dia. Os insights mostram o que funciona para você, sem gráfico de produtividade culpando ninguém.",
    f3_list=["Sequência de dias", "Tempo de tela × pausas", "Padrões de humor"],
    f3_week="Sua semana", f3_days=["Dom", "Seg", "Ter", "Qua", "Qui", "Sex", "Sáb"], f3_noticed="A capi reparou",
    f3_insight="Nos dias com 8 pausas ou mais, você marcou “no flow”.",
    capi_title="A capi é de boa.", capi_text="O tom é leve, meio seco e nunca culpado.",
    quotes=[("“Faz 90 minutos sem água. Eu estou literalmente dentro dela.”", "pausa"),
            ("“Foco concluído. Eu teria tirado um cochilo, mas parabéns.”", "focada"),
            ("“Sete dias seguidos. A gente nem está competindo, mas está ganhando.”", "comemorando")],
    privacy=[("🔒", "Sem conta", "Abra e use. Nada de cadastro."),
             ("💻", "Tudo no seu Mac", "Diário e números ficam só no seu computador."),
             ("🙅", "Sem anúncios", "E sem vender dado nenhum."),
             ("🪶", "Levinho", "App nativo em Swift, que quase não gasta bateria.")],
    faq_title="Perguntas",
    faq=[("O Mac diz que não pode abrir o app. E agora?", "Na primeira vez, o macOS bloqueia apps baixados fora da App Store. Abra Ajustes do Sistema › Privacidade e Segurança, role até o aviso do Rootinie e clique em “Abrir Mesmo Assim”. Isso só precisa ser feito uma vez."),
         ("É gratuito?", "Sim. O Rootinie é gratuito. Se quiser apoiar, tem o Buy Me a Coffee no rodapé."),
         ("Funciona no Windows ou no Linux?", "A versão nova é feita para o Mac, em Swift, para ser leve e nativa."),
         ("Ele vai me interromper no meio de uma reunião?", "Não se você estiver em modo foco. E ele pausa sozinho quando você se afasta do Mac."),
         ("Dá para mudar horários e intervalos?", "Sim: o horário do bom dia e do fim do dia, o intervalo de cada pausa, os fins de semana e o som.")],
    final_title="A capi está esperando.<br>De boa, sem pressa.",
    final_note="Gratuito · macOS 15 ou mais recente",
    coffee="Apoie o projeto", privacy_link="Privacidade", made="Feito com calma no Brasil 🇧🇷",
)

EN = dict(
    lang="en", prefix="../", other="/", other_label="PT", this_label="EN",
    title="Rootinie — a capybara that looks after you while you work",
    description="A Mac menu bar app that reminds you to drink water, rest your eyes and breathe, opens and closes your day, and respects your focus. Free, no account.",
    nav_how="How it works", nav_capi="Meet Capi", nav_faq="FAQ", download="Download for Mac",
    hero_pill="🍃 Menu bar app for Mac · free",
    hero_title="A capybara that looks after you while you work.",
    hero_text="Rootinie reminds you to drink water, rest your eyes and breathe, opens and closes your day, and holds reminders while you focus. All with the calm of someone who spends the day in a hot tub.",
    hero_more="See how it works", hero_note="macOS 15 or later · no account · your data stays on your Mac",
    m_date="Saturday, December 12", m_greet="Good morning, Ali", m_streak="🔥 6-day streak", m_focus="Today’s focus",
    m_task="Finish the insights screen", m_start="▶ Start focus · 1 h 30 min", m_breaks="Breaks",
    m_cups="glasses", m_eyes="no rest", m_breath="breaths",
    n_title="Capi is already in the tub", n_body="1 h 30 min without water. Stand up, fill a glass, come back.", n_now="Rootinie · now",
    strip=["💧 Water", "👀 Eyes", "🍃 Breathing", "☀️ Good morning", "🎧 Focus mode", "🌙 End of day", "📔 Journal"],
    day_title="A day with Capi", day_text="No productivity guilt. Capi just shows up at the right time.",
    day=[("9 AM", "Good morning", "Opens on its own with yesterday’s note to yourself and today’s most important task.", "sentada", "var(--honey-soft)"),
         ("10 AM", "Focus mode", "Capi puts on headphones and holds your reminders. Time left shows in the menu bar.", "focada", "var(--moss-soft)"),
         ("All day", "Breaks", "Water, eyes and breathing in small guided windows, from 20 seconds to a minute.", "pausa", "var(--water-soft)"),
         ("6 PM", "End of day", "How it went, a few thoughts and a note for tomorrow. Then Capi goes to sleep.", "dormindo", "var(--night)")],
    f1_title="Breaks you actually want to take",
    f1_text="Instead of a dry alert, a small guided window: glasses that fill up, a circle to breathe along with, and 20 seconds looking out the window.",
    f1_list=["Guided 4-4-6 breathing", "The 20-20-20 rule for your eyes", "A water goal that fits you"],
    f1_mock_title="Water time", f1_mock_text="Capi is already in the tub.", f1_mock_count="of 8 glasses", f1_mock_btn="Had a glass ✓",
    f2_title="Reminders that respect your focus",
    f2_text="Rootinie notices when you step away, when you’re in focus mode and when the workday is over. Then it stays quiet.",
    f2_list=["Pauses when you walk away", "Total silence in focus mode", "Only on work days and hours"],
    f2_mode="Focus mode", f2_left="Ends at 11:30", f2_on="Focusing on", f2_hint="Capi is holding your reminders.",
    f3_title="A week that explains itself",
    f3_text="The journal keeps each day’s mood and notes. Insights show what works for you, without a productivity chart blaming anyone.",
    f3_list=["Day streaks", "Screen time × breaks", "Mood patterns"],
    f3_week="Your week", f3_days=["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"], f3_noticed="Capi noticed",
    f3_insight="On days with 8 or more breaks, you marked “in the flow”.",
    capi_title="Capi is chill.", capi_text="Light, a little dry, never guilt-trippy.",
    quotes=[("“90 minutes without water. I’m literally sitting in it.”", "pausa"),
            ("“Focus done. I would have napped, but congrats.”", "focada"),
            ("“Seven days in a row. We’re not competing, but we’re winning.”", "comemorando")],
    privacy=[("🔒", "No account", "Open it and go. No sign-up."),
             ("💻", "All on your Mac", "Your journal and numbers stay on your computer."),
             ("🙅", "No ads", "And no selling of any data."),
             ("🪶", "Lightweight", "A native Swift app that barely touches your battery.")],
    faq_title="FAQ",
    faq=[("My Mac says it can’t open the app. What now?", "The first time, macOS blocks apps downloaded outside the App Store. Open System Settings › Privacy & Security, scroll to the Rootinie notice and click “Open Anyway”. You only need to do this once."),
         ("Is it free?", "Yes. Rootinie is free. If you’d like to support it, there’s Buy Me a Coffee in the footer."),
         ("Does it work on Windows or Linux?", "The new version is built for the Mac, in Swift, to be light and native."),
         ("Will it interrupt me in a meeting?", "Not if you’re in focus mode. And it pauses on its own when you step away."),
         ("Can I change times and intervals?", "Yes: when your day starts and ends, each break’s interval, weekends and sound.")],
    final_title="Capi is waiting.<br>No rush.",
    final_note="Free · macOS 15 or later",
    coffee="Support the project", privacy_link="Privacy", made="Made calmly in Brazil 🇧🇷",
)


def v(path: str) -> str:
    """Endereço com a versão do arquivo, para o navegador não usar uma cópia antiga."""
    digest = hashlib.sha1((ROOT / path.lstrip("/")).read_bytes()).hexdigest()[:8]
    return f"{path}?v={digest}"


def page(t: dict) -> str:
    img = lambda name: v(f'/img/capi-{name}.png')
    strip = "".join(f"<span>{s}</span>" for s in t["strip"] * 4)
    day = "".join(
        f'''<article class="card reveal" style="transition-delay:{i * 70}ms">
          <div class="art" style="background:{bg}"><img class="breathe" src="{img(pose)}" alt="" width="220" height="220" loading="lazy"></div>
          <div class="when">{when}</div><h3>{title}</h3><p>{text}</p>
        </article>''' for i, (when, title, text, pose, bg) in enumerate(t["day"]))
    li = lambda items: "".join(f"<li>{x}</li>" for x in items)
    quotes = "".join(
        f'''<div class="quote reveal" style="transition-delay:{i * 90}ms"><div class="card">{q}</div>
        <img class="breathe" src="{img(pose)}" alt="" width="150" height="150" loading="lazy"></div>''' for i, (q, pose) in enumerate(t["quotes"]))
    privacy = "".join(
        f'<div class="card reveal"><span class="emoji">{e}</span><strong>{h}</strong><p>{p}</p></div>' for e, h, p in t["privacy"])
    faq = "".join(
        f'<details{" open" if i == 0 else ""}><summary>{q}</summary><p>{a}</p></details>' for i, (q, a) in enumerate(t["faq"]))
    heights = [(0, 0), (6.5, 8), (7.2, 9), (8.1, 4), (5.9, 8), (6.4, 7), (2.1, 5)]
    chart = "".join(
        f'<div><span class="pair"><i style="height:{max(4, h * 13)}px;background:{"var(--terra)" if i == 3 else "#a8643d"}"></i>'
        f'<i style="height:{max(4, p * 9)}px;background:var(--breathe)"></i></span>{d}</div>'
        for i, ((h, p), d) in enumerate(zip(heights, t["f3_days"])))
    cups = "".join(f'<i class="{"full" if i < 3 else ""}"></i>' for i in range(8))
    lang_this = f'<span class="on" aria-current="true">{t["this_label"]}</span>'
    lang_other = f'<a href="{t["other"]}" hreflang="{"en" if t["lang"] == "pt-BR" else "pt-BR"}">{t["other_label"]}</a>'
    langs = lang_this + lang_other if t["lang"] == "pt-BR" else lang_other + lang_this

    return f'''<!DOCTYPE html>
<html lang="{t["lang"]}">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{t["title"]}</title>
<meta name="description" content="{t["description"]}">
<meta property="og:title" content="{t["title"]}">
<meta property="og:description" content="{t["description"]}">
<meta property="og:type" content="website">
<meta property="og:image" content="https://rootinie.pages.dev/img/icon.png">
<meta name="theme-color" content="#f6f0e4">
<link rel="alternate" hreflang="pt-BR" href="/">
<link rel="alternate" hreflang="en" href="/en/">
<link rel="alternate" hreflang="x-default" href="/">
<link rel="icon" type="image/png" href="{v("/favicon.png")}">
<link rel="apple-touch-icon" href="{v("/img/icon.png")}">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,600&family=Nunito:wght@400;600;700;800;900&display=swap" rel="stylesheet">
<link rel="stylesheet" href="{v("/styles.css")}">
</head>
<body>

<header class="wrap nav">
  <a class="brand" href="{"/en/" if t["lang"] == "en" else "/"}"><img src="{v("/img/icon.png")}" alt="" width="44" height="44">Rootinie</a>
  <nav class="nav-links">
    <a href="#dia">{t["nav_how"]}</a>
    <a href="#capi">{t["nav_capi"]}</a>
    <a href="#faq">{t["nav_faq"]}</a>
    <div class="lang" role="group" aria-label="Idioma / Language">{langs}</div>
    <a class="btn btn-primary" href="{RELEASES}">{APPLE}{t["download"]}</a>
  </nav>
</header>

<main>
<div class="wrap hero">
  <div class="hero-copy">
    <span class="pill">{t["hero_pill"]}</span>
    <h1>{t["hero_title"]}</h1>
    <p>{t["hero_text"]}</p>
    <div class="hero-ctas">
      <a class="btn btn-primary" href="{RELEASES}">{APPLE}{t["download"]}</a>
      <a class="btn btn-plain" href="#dia">{t["hero_more"]} →</a>
    </div>
    <span class="hero-note">{t["hero_note"]}</span>
  </div>

  <div class="stage" aria-hidden="true">
    <div class="blob"></div>
    <div class="sun"></div>
    {SPARK.format(style="left:4%;top:6%")}
    {SPARK.format(style="right:2%;top:58%;color:var(--terra);width:20px")}
    <div class="panel float">
      <div class="mock">
        <div class="row"><img class="thumb" src="{img("sentada")}" alt="">
          <div><div class="tiny">{t["m_date"]}</div><div class="greet">{t["m_greet"]}</div><span class="pill" style="font-size:10px;padding:2px 8px">{t["m_streak"]}</span></div></div>
        <div class="box"><div class="label">{t["m_focus"]}</div><strong>{t["m_task"]}</strong><div style="margin-top:8px"><span class="mini-btn">{t["m_start"]}</span></div></div>
        <strong>{t["m_breaks"]}</strong>
        <div class="tiles">
          <div class="tile" style="background:var(--water-soft)">💧<b>3/8</b><span>{t["m_cups"]}</span></div>
          <div class="tile" style="background:var(--eyes-soft)">👀<b>38m</b><span>{t["m_eyes"]}</span></div>
          <div class="tile" style="background:var(--breathe-soft)">🍃<b>1</b><span>{t["m_breath"]}</span></div>
        </div>
      </div>
    </div>
    <img class="capi-big breathe" src="{img("sentada")}" alt="" width="360" height="360">
    <div class="notif">
      <div class="notif-card"><img src="{img("pausa")}" alt="">
        <div><small>{t["n_now"]}</small><div><strong>{t["n_title"]}</strong></div><div>{t["n_body"]}</div></div></div>
    </div>
  </div>
</div>

<div class="strip" aria-hidden="true"><div class="strip-track">{strip}</div></div>

<section id="dia">
  <div class="wrap">
    <div class="section-head reveal"><h2>{t["day_title"]}</h2><p>{t["day_text"]}</p></div>
    <div class="day">{day}</div>
  </div>
</section>

<section class="features">
  <div class="wrap">
    <div class="feature">
      <div class="feature-copy reveal"><h2>{t["f1_title"]}</h2><p>{t["f1_text"]}</p><ul>{li(t["f1_list"])}</ul></div>
      <div class="feature-stage reveal" style="background:var(--water-soft)">
        <div class="mock" style="width:min(360px,100%);text-align:center;justify-items:center">
          <img class="breathe" src="{img("pausa")}" alt="" width="170" height="170" style="border:1.5px solid var(--ink);border-radius:30px;background:var(--water-soft)">
          <h3>{t["f1_mock_title"]}</h3><span class="muted">{t["f1_mock_text"]}</span>
          <div><b style="font-size:40px;font-weight:900">3</b> <span class="muted">{t["f1_mock_count"]}</span></div>
          <div class="cups">{cups}</div>
          <span class="mini-btn" style="background:var(--water);width:100%;padding:10px">{t["f1_mock_btn"]}</span>
        </div>
      </div>
    </div>

    <div class="feature flip">
      <div class="feature-copy reveal"><h2>{t["f2_title"]}</h2><p>{t["f2_text"]}</p><ul>{li(t["f2_list"])}</ul></div>
      <div class="feature-stage reveal" style="background:var(--moss-soft)">
        <div class="mock night" style="width:min(340px,100%)">
          <div class="row"><img class="thumb" src="{img("focada")}" alt="" style="background:var(--moss-soft)">
            <div><div class="tiny">{t["f2_mode"]}</div><div style="font-size:38px;font-weight:900;line-height:1">62:10</div><div class="muted" style="font-size:12px">{t["f2_left"]}</div></div></div>
          <div class="bar"><i></i></div>
          <div class="box" style="background:var(--night-raised);box-shadow:none;border-color:rgba(169,209,186,.5)"><div class="label">{t["f2_on"]}</div><strong>{t["m_task"]}</strong></div>
          <span class="muted" style="font-size:12px">{t["f2_hint"]}</span>
        </div>
      </div>
    </div>

    <div class="feature">
      <div class="feature-copy reveal"><h2>{t["f3_title"]}</h2><p>{t["f3_text"]}</p><ul>{li(t["f3_list"])}</ul></div>
      <div class="feature-stage reveal" style="background:var(--honey-soft)">
        <div class="mock" style="width:min(420px,100%)">
          <h3>{t["f3_week"]}</h3>
          <div class="chart">{chart}</div>
          <div class="box row" style="background:var(--honey-soft)"><img src="{img("focada")}" alt="" width="48" height="48" style="border:1.5px solid var(--ink);border-radius:10px;background:var(--paper)">
            <div><div class="label" style="color:var(--terra)">{t["f3_noticed"]}</div><strong>{t["f3_insight"]}</strong></div></div>
        </div>
      </div>
    </div>
  </div>
</section>

<section id="capi">
  <div class="wrap">
    <div class="section-head reveal"><h2>{t["capi_title"]}</h2><p>{t["capi_text"]}</p></div>
    <div class="quotes">{quotes}</div>
  </div>
</section>

<div class="privacy"><div class="wrap privacy-grid">{privacy}</div></div>

<section id="faq">
  <div class="wrap">
    <div class="section-head reveal"><h2>{t["faq_title"]}</h2></div>
    <div class="faq">{faq}</div>
  </div>
</section>

<div class="final" id="download">
  <div class="wrap">
    <div class="final-capi"><img class="breathe" src="{img("sentada")}" alt="" width="230" height="230" loading="lazy"></div>
    <h2>{t["final_title"]}</h2>
    <a class="btn btn-light" href="{RELEASES}">{APPLE}{t["download"]}</a>
    <p>{t["final_note"]}</p>
    <footer>
      <span class="brand">Rootinie</span>
      <a href="{GITHUB}">GitHub</a>
      <a href="{COFFEE}">{t["coffee"]}</a>
      <span>{t["made"]}</span>
    </footer>
  </div>
</div>
</main>

<script>
  // Mostra cada bloco quando ele entra na tela.
  const io = new IntersectionObserver((entries) => {{
    for (const e of entries) if (e.isIntersecting) {{ e.target.classList.add("in"); io.unobserve(e.target); }}
  }}, {{ threshold: 0.15 }});
  document.querySelectorAll(".reveal").forEach((el) => io.observe(el));
</script>
</body>
</html>
'''


if __name__ == "__main__":
    (ROOT / "index.html").write_text(page(PT), encoding="utf-8")
    (ROOT / "en").mkdir(exist_ok=True)
    (ROOT / "en" / "index.html").write_text(page(EN), encoding="utf-8")
    print("landing/index.html e landing/en/index.html gerados")
