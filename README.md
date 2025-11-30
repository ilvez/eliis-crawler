# ELIIS Crawler

## Eesti keeles

Tööriist oma lapse ELIISist lasteaia päeviku piltide allalaadimiseks.

Skript laeb alla kõik laste päeviku pildid ELIIS platvormilt. Pildid salvestatakse kaustadesse lapse eesnime ja kuupäeva järgi: `downloads/{Eesnimi}/{YYYY-MM-DD}/`.

### Eeldused

Skript on arendatud Linux platformil ja võib vajada kohandamist. Üldised eeldused:
- Ruby 3.4+
- Bundler
- Chromium (`/usr/bin/chromium`)
- Node.js (Playwright jaoks)

### Paigaldus

```bash
bundle install
npx playwright install chromium
```

### Kasutamine

#### 1. Autentimine

```bash
bundle exec ruby auth.rb
```

Avaneb brauser, kus saad sisse logida HarID kaudu. Pärast 2FA läbimist salvestatakse küpsised faili `run/cookies.json`.

#### 2. Piltide allalaadimine

```bash
bundle exec ruby crawler.rb
```

Skript laeb alla kõik päeviku pildid kõigi laste jaoks.

### Väljund

```
downloads/
├── Eesnimi1/
│   ├── 2024-01-15/
│   │   ├── pilt1.jpg
│   │   └── pilt2.jpg
│   └── 2024-01-10/
│       └── pilt3.jpg
└── Eesnimi2/
    └── ...
```

### Märkused

- Küpsised kehtivad ~1 aasta
- Juba allalaaditud pilte ei laeta uuesti

---

## In English

A tool for downloading diary images from ELIIS kindergarten platform.

Script downloads all children's diary images from ELIIS platform. Images are saved in folders by child's first name and date: `downloads/{FirstName}/{YYYY-MM-DD}/`.

### Prerequisites

- Ruby 3.4+
- Bundler
- Chromium (`/usr/bin/chromium`)
- Node.js (for Playwright)

### Installation

```bash
bundle install
npx playwright install chromium
```

### Usage

#### 1. Authentication

```bash
bundle exec ruby auth.rb
```

A browser window opens where you can log in via HarID. After completing 2FA, cookies are saved to `run/cookies.json`.

#### 2. Download images

```bash
bundle exec ruby crawler.rb
```

Script downloads all diary images for all children.

### Output

```
downloads/
├── FirstName1/
│   ├── 2024-01-15/
│   │   ├── image1.jpg
│   │   └── image2.jpg
│   └── 2024-01-10/
│       └── image3.jpg
└── FirstName2/
    └── ...
```

### Notes

- Cookies are valid for ~1 year
- Already downloaded images are skipped
