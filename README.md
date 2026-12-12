# Revival Church of Indy — website

Static website for [Revival Church of Indy](https://www.facebook.com/revivalchurchofindy/), 1605 E 106th St, Indianapolis, IN.
Plain HTML, CSS and JavaScript, no framework. Hosted on Cloudflare Pages at
**https://revivalchurchofindy.com**, deployed on every push to `main`.

## Layout

```
src/            source files (edit these)
  index.html
  styles.css
  main.js       service times live at the top of this file (SERVICE_TIMES)
  favicon.svg
build.mjs       minifies src/ into dist/ (csso, terser, html-minifier-terser)
```

## Develop

```sh
npm install
npm run build     # writes dist/
npm run serve     # preview dist/ locally
```

## Update service times

Edit `SERVICE_TIMES` at the top of `src/main.js` (shown in the hero and on the Plan a visit card):

```js
const SERVICE_TIMES = [
  { day: "Sunday", time: "3:00 PM", label: "Church Service" },
  { day: "Saturday", time: "5:00 PM", label: "Bible Study" },
  { day: "Tuesday", time: "7:00 PM", label: "Prayer Night" },
];
```

While the list is empty, the site asks visitors to call or message for times.

## Deploy

Push to `main`. Cloudflare Pages (Git integration) runs `npm run build` and publishes `dist/`.
Every other branch gets its own preview URL on `*.pages.dev`.

## Hosting

Everything lives in one Cloudflare account:

| Piece | Setting |
|---|---|
| Domain registration and DNS | Cloudflare Registrar, zone `revivalchurchofindy.com` |
| Pages project | build command `npm run build`, output directory `dist`, production branch `main` |
| Custom domains | `revivalchurchofindy.com` and `www.revivalchurchofindy.com`, attached to the Pages project |
