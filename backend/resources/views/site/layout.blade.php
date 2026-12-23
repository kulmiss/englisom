{{-- One small page style for the whole website: no JavaScript, no outside files, fast on slow phones. --}}
<!DOCTYPE html>
<html lang="so">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>@yield('title', 'EngliSom')</title>
    <meta name="description" content="@yield('description', 'Ku baro Ingiriisiga af Soomaali.')">
    <meta name="theme-color" content="#5B4CF0">
    <style>
        :root { --bg: #F6F5FB; --card: #fff; --ink: #14142B; --muted: #62627C; --primary: #5B4CF0; --line: #E6E4F0; }
        @media (prefers-color-scheme: dark) { :root { --bg: #14142B; --card: #1E1E3A; --ink: #F3F2FF; --muted: #B4B3CC; --primary: #A79DFF; --line: #34345A; } }
        * { box-sizing: border-box; }
        body { margin: 0; background: var(--bg); color: var(--ink); font: 17px/1.6 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; }
        .wrap { max-width: 720px; margin: 0 auto; padding: 24px 20px 48px; }
        header a { color: var(--primary); font-weight: 800; font-size: 22px; text-decoration: none; }
        main { background: var(--card); border: 1px solid var(--line); border-radius: 22px; padding: 28px 24px; margin-top: 20px; overflow-wrap: anywhere; }
        h1 { font-size: 30px; line-height: 1.2; margin: 0 0 12px; }
        h2 { font-size: 20px; margin: 28px 0 8px; }
        p, ul, ol { margin: 0 0 12px; }
        ul, ol { padding-left: 22px; }
        a { color: var(--primary); }
        .muted { color: var(--muted); }
        .button { display: inline-block; background: #5B4CF0; color: #fff; font-weight: 800; text-decoration: none; padding: 14px 22px; border-radius: 16px; margin: 8px 0 16px; }
        hr { border: 0; border-top: 1px solid var(--line); margin: 32px 0; }
        footer { margin-top: 20px; color: var(--muted); font-size: 15px; }
        footer a { margin-right: 16px; }
    </style>
</head>
<body>
    <div class="wrap">
        <header><a href="/">EngliSom</a></header>
        <main>@yield('content')</main>
        <footer>
            <a href="/privacy">Asturnaanta (Privacy)</a>
            <a href="/terms">Shuruudaha (Terms)</a>
            <a href="/delete-account">Tirtir akoonka (Delete account)</a>
        </footer>
    </div>
</body>
</html>
