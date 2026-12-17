# How to publish the archeus website

Follow the steps in order. The plan uses **Cloudflare**: it charges nothing for visitors' downloads, which matters because
the films are large. The short **Netlify** route at the end is quicker but its free plan runs out sooner.

Host facts were checked on December 17, 2026. Buttons and prices can change.

## Before you start

You need:

- This project on your Mac: `~/Documents/Codex/2026-12-05/all-right/work/archeus`
- A card, to buy a domain. Cloudflare may also ask for one to turn on film storage.
- These decisions: your domain, the name that publishes archeus, a public contact email, and the US state whose law applies.

**Settle these before the public sees it:**

- [ ] **Legal pages.** Terms and Privacy are drafts. Have a lawyer check them. Two blanks need an answer from you:
      how payment and refunds work, and whether lecture transcription runs on the device or uses a service.
- [ ] **Prices.** The site says they are proposals and billing isn't live. Decide whether to show them yet.
- [ ] **Fonts.** The site uses FK Grotesk *Trial*. Have a web licence in place, and swap in the licensed files.
- [ ] **Downloads.** There are no download links yet, so each app shows as preview only. See "Add app downloads" below.

## Publish on Cloudflare

### 1. Get the domain

1. Create an account at <https://dash.cloudflare.com>.
2. Buy a domain there under **Domain Registration**. If you already own one elsewhere, choose to add a domain, then change
   its nameservers at the company you bought it from to the two Cloudflare gives you. Wait until it shows as **Active**.

The steps below use `example.com`. Use your own domain instead.

### 2. Fill in your details

Open `site-settings.json` and fill in all five. Leave out `https://`.

```json
{
  "domain": "example.com",
  "films_domain": "films.example.com",
  "publisher_name": "Your name or company",
  "contact_email": "hello@example.com",
  "state": "Pennsylvania"
}
```

`films_domain` is needed because Cloudflare's website hosting refuses files over 25 MB, and three films are bigger. They go
in Cloudflare's file storage (R2) instead, at full quality.

### 3. Make the upload folders

```bash
cd ~/Documents/Codex/2026-12-05/all-right/work/archeus && python3 tools/publish.py
```

This makes two folders and lists anything still unfinished:

- `publish/site`: the website (about 13 MB)
- `publish/films`: the six films (about 210 MB)

Never edit these folders. They are made again each time.

### 4. Upload the films

1. In Cloudflare, open **R2 object storage > Overview** and turn R2 on if asked.
2. Create a bucket called `archeus-films`.
3. Open it, choose **Upload**, and drag in the six files from inside `publish/films`. Don't drag the folder itself: the
   films must sit at the top of the bucket.
4. Open **Settings > Custom Domains > Add**, type `films.example.com`, then **Continue** and **Connect Domain**.
5. When it says **Active**, open `https://films.example.com/archeus-chat.mp4`. The film should play.

Storage is free up to 10 GB, and Cloudflare doesn't charge for the downloads. Don't use the `r2.dev` address: it's limited
and meant for testing.

### 5. Upload the website

1. Open **Workers & Pages > Create application > Get started > Drag and drop your files**.
2. Name the project `archeus` and drag in the `publish/site` folder.
3. Choose **Deploy site**, then **Save and Deploy** if it appears.
4. Open the `….pages.dev` address it gives you. **The site is now on the internet**: anyone with that address can open it.

### 6. Connect your domain

1. In the project, open **Custom domains > Set up a custom domain**.
2. Type `example.com`, choose **Continue**, and confirm.
3. Do it again for `www.example.com`.

It can take a few minutes. Always add the domain here, not only in the DNS page, or visitors get an error.

### 7. Check it

- [ ] The home page opens at `https://example.com`, with a padlock
- [ ] All six films play, with sound and captions
- [ ] Every app page opens, and so does `timefold.html`
- [ ] It looks right on your iPhone
- [ ] Terms and Privacy have no yellow `[blanks]`
- [ ] Texting yourself the link shows a picture

## Change the site later

1. Make the change in `dist/client`, never in `publish`. Or ask Claude to.
2. Run the command in step 3 again.
3. In the Pages project, choose **Create a new deployment** and drag in `publish/site`.
4. If a film changed, upload it to the bucket under the same name **before** step 3.
5. Save the work to GitHub: `git add -A && git commit -m "Update site" && git push`

If something breaks, open the project's **Deployments** and roll back to the last good one.

### Add app downloads

Put each link between the quotes in `dist/client/download-links.js`: `store` for the App Store, `mac` for a Mac
installer. Put installers in the R2 bucket, not on the site, because they'll be over 25 MB. Then publish again.

## The quicker route: Netlify

1. In `site-settings.json`, set `domain` and leave `films_domain` **empty**. The films then stay with the site.
2. Run the command in step 3.
3. Sign in at <https://app.netlify.com/drop> and drag in `publish/site`.
4. Open **Domain management > Add a domain > Add a domain you already own** and follow the steps.

The free plan covers roughly 15 GB of downloads a month, about 175 full plays of the longest film. After that, **Netlify
takes the site offline** until the next month or until you pay. Netlify doesn't publish a size limit for each file, and
this route hasn't been tested with the 85 MB film.

## What works, and what doesn't yet

- **Sign-in** worked only on the Codex host, which supplied "Continue with ChatGPT". The published version has no accounts:
  a visitor's plan is saved in their own browser, and the Privacy page says so. Real accounts need a sign-in service and
  a database. The old server code is in `dist/server` and `drizzle`. **Don't put that server on another host as it is**:
  it trusts sign-in details that only Codex's host can vouch for, so anyone could fake them.
- **Payments** don't exist yet. Nothing on the site can charge anyone.

## What's in this project

| Where | What |
|---|---|
| `dist/client` | The website: pages, styles, films, images, fonts. **Edit this.** |
| `site-settings.json` | Your domain, name, email and state |
| `tools/publish.py` | Makes the upload folders |
| `tools/app-pages.py` | Rebuilds the six app pages after a change to the home page |
| `film/` | The films' code, narration and notes |
| `film/recorder/render-all.sh` | Makes all six films again from the recordings |
| `film-sources/` | The films' raw recordings. **Only on your Mac** |
| `publish/` | Made by `publish.py`. Safe to delete |

**Back up `film-sources` to an external drive.** It's 5.7 GB, too big for GitHub. You don't need it to publish, only to
re-edit the films. Re-making films also needs Xcode and ffmpeg, which is in the `film-encoder` folder next to this project.

Don't run the old `build-site.py` in the folder above this one. It would overwrite the home page.
