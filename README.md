# Revival Church of Indy — website

Static website for [Revival Church of Indy](https://www.facebook.com/revivalchurchofindy/), 1605 E 106th St, Indianapolis, IN.
Plain HTML, CSS and JavaScript, no framework. Hosted on Amazon S3 behind CloudFront at
**https://www.revivalchurchofindy.com**.

Preview (GitHub Pages, deployed on every push to `main`): https://colin99d.github.io/revival-church-indy-web/

## Layout

```
src/            source files (edit these)
  index.html
  styles.css
  main.js       service times live at the top of this file (SERVICE_TIMES)
  favicon.svg
build.mjs       minifies src/ into dist/ (csso, terser, html-minifier-terser)
deploy.sh       uploads dist/ to S3 and invalidates CloudFront
infra/setup.sh  one-time AWS setup: domain, certificate, CloudFront, DNS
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

Uses the `church` AWS CLI profile (account 373026578080). Sign in with `aws login --profile church`.

```sh
DISTRIBUTION_ID=<cloudfront id> npm run deploy
```

## AWS resources

| Resource | Region | Name |
|---|---|---|
| S3 bucket (private, CloudFront-only access) | us-east-2 | `revivalchurchofindy-site` |
| CloudFront distribution + Origin Access Control | global | `revivalchurchofindy-oac` |
| ACM certificate (CloudFront requires us-east-1) | us-east-1 | `revivalchurchofindy.com`, `www.` |
| Route 53 domain and hosted zone | global | `revivalchurchofindy.com` |

`infra/setup.sh` creates whatever of the above is missing and is safe to re-run.
It needs `infra/contact.json` (registrant contact, git-ignored; see `infra/contact.example.json`).
