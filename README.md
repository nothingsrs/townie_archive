# Townie Archive

I built this free tracker for Sims 4 save and forever world data. It's for data nerds who want to keep track of their households, Sims, lots, clubs, dynasties, and more for each save.

**Live at [towniearchive.com](https://towniearchive.com)**

![The Townie Archive dashboard](app/assets/images/landing/dashboard-wide.webp)

Townie Archive is made by [Naïka @ Nothing Serious](https://nothingserious.online). The Sims 4 belongs to EA. Mods and this site are not affiliated with EA.

## What it does

- **Saves:** keep track of several saves, and duplicate, export or delete them
- **Worlds:** keep track of every world and lot in your game, with your own names, lot types, build progress, lot values, and more
- **Households:** keep track of funds, generations, homes, members, and pets
- **Sims:** keep track of ages, life states, careers, after school activities, traits, skills, relationships, and more
- **Clubs and dynasties:** keep track of members, leaders and heads, requirements, ideals, alliances and rivalries
- **Mods & CC:** you can have one library per account, and decide what each save needs, and whether it's installed
- **Dashboard:** see totals, breakdowns, and progress bars. And see a list of things to sort out.
- **Photos:** add a photo to Sims, households, lots, clubs, dynasties, and pets, and download them all as a zip
- **Themes:** pick from 12 colors, 12 backgrounds, and 9 kinds of title letters, in light or dark mode
- **Guestbook:** sign it for everyone to see
- **Import and export:** bring in Households, Sims, and Pets from a spreadsheet, export all your save data as a backup, and import that backup again. Photos download separately.

Additionally: this website follows the game's rules when it comes to limits such as household sizes and number of traits. But, we'll show you a reminder instead of blocking you if you want to extend those limits because of your use of mods.

## Built with

- Ruby 4.0.10 and Rails 8.1
- PostgreSQL
- Hotwire (Turbo and Stimulus) with import maps
- Plain CSS
- Solid Queue, Solid Cache, and Solid Cable
- Active Storage and Cloudflare R2 for photos
- Resend for email, and Discord for social login
- Umami for site stats

## Running it locally

```bash
git clone https://github.com/nothingsrs/townie_archive.git
cd townie_archive
bundle install
bin/rails db:prepare
bin/rails db:seed
bin/rails server
```

Then open [localhost:3000](http://localhost:3000) and create an account.

### The game's data

Worlds, lots, careers, skills, relationship labels, and the rest of the game's data come from a Google Sheet I created, and are stored in `db/seeds/*.yml`. `bin/rails db:seed` loads them. It only adds or updates entries so it's safe to run again after data changes.

### Credentials

Keys live in Rails encrypted credentials. To edit them:

```bash
EDITOR=nano bin/rails credentials:edit
```

The app expects:

- `discord: client_id` and `discord: client_secret` for Discord login
- a Resend API key for sending emails

Without them the app will run locally, but those features won't work. Don't commit `config/master.key`.

### Photos

Photos you add locally are saved in `storage/`, so there's nothing to set up. The live website keeps them in a private Cloudflare R2 bucket.

Browsers shrink each photo and upload it straight to the bucket, so the bucket's CORS policy has to allow `GET` and `PUT` from the website. To test a bucket and its keys before using them:

```bash
bin/rails photos:check
```

## Tests

```bash
bin/rails test
```

GitHub also runs these on every push to `main` and every pull request. You can run them yourself first:

```bash
bin/rubocop         # code style (add -a to fix it)
bin/brakeman        # security problems in the code
bin/bundler-audit   # gems with known security problems
bin/importmap audit # JavaScript packages with known security problems
```

Brakeman warnings that were checked and are safe are in `config/brakeman.ignore`, each with the reason. Dependabot opens pull requests every week when there are updates.

## Deployment

Pushing to `main` deploys the website. Production runs on [Render](https://render.com), using the Dockerfile that comes with Rails, with one Render Postgres instance:

- `DATABASE_URL` points at the main database. The cache, queue and cable databases sit beside it in the same instance, named with `_cache`, `_queue` and `_cable` added (see `config/database.yml`).
- Background jobs run inside the web service, in Solid Queue's async mode, to stay within 512 MB of memory.
- Each deploy runs `bin/rails db:prepare` (from the Dockerfile) and `bin/rails db:seed` (Render's pre-deploy command).
- Photos that were deleted or never saved are cleaned up on a schedule (see `config/recurring.yml`).

Environment variables on the web service:

| Variable | Value |
| --- | --- |
| `DATABASE_URL` | The database's internal URL |
| `RAILS_MASTER_KEY` | The contents of `config/master.key` |
| `SOLID_QUEUE_IN_PUMA` | `true` |
| `SOLID_QUEUE_SUPERVISOR_MODE` | `async` |
| `R2_BUCKET` | The bucket's name. Adding photos is off until this is set. |
| `R2_ENDPOINT` | The bucket's S3 address, ending in `r2.cloudflarestorage.com` |
| `R2_ACCESS_KEY_ID` | From an R2 token that can read and write the bucket |
| `R2_SECRET_ACCESS_KEY` | From the same token |

## Feedback

Found a bug or have an idea? Use the feedback form on the website, or email [hello@towniearchive.com](mailto:hello@towniearchive.com).

## License

[MIT](LICENSE). The game's data in `db/seeds` describes The Sims 4, which belongs to EA. The fonts have their own open licenses, in `app/assets/Fonts`.