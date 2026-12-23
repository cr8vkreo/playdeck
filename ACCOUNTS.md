# Player accounts

Optional accounts for CR8V Station: an email and a password that can be set anew with a code by email. Name, picture, avatar, friends, trophies and game saves follow the player to any computer. Without an account everything works as before, and until the steps below are done nobody sees an account page at all.

It runs on **your own free Supabase project**. Supabase is a hosted login and database service. Its free plan covers 50,000 players a month and 500 MB of saves; the games' saves are a few kilobytes each.

## Switch it on (about 20 minutes, once)

**1. Make the project.** On supabase.com make a free account and a new project. Pick any name, let it make a database password and keep that password in your password manager. CR8V Station never needs it.

**2. Put in the rules.** In the project open **SQL Editor**, paste everything from `tools/accounts/setup.sql`, press **Run**. It makes the tables and the rules that let each player see only their own save. Running it again does no harm.

**3. Let it send emails.** Supabase's own mail only reaches you, so players need a real sender. The simplest is a Gmail address made just for this:
   - Make a new Gmail account, switch on 2-Step Verification, then make an **app password** (Google Account > Security > 2-Step Verification > App passwords).
   - In Supabase: **Authentication > Emails > SMTP Settings**, switch on custom SMTP. Host `smtp.gmail.com`, port `465`, username and sender are the new Gmail address, password is the app password, sender name `CR8V Station`.
   - Do not use your personal Gmail: players see the address. Google limits how much a Gmail account sends in a day, and new ones less. If you outgrow it, any mail service with SMTP works in the same place.

**4. Make the emails show a code.** In **Authentication > Emails > Templates**:
   - *Confirm sign up*: subject `Your CR8V Station code`, body from `tools/accounts/confirm.html`.
   - *Reset password*: subject `Your new password code`, body from `tools/accounts/reset.html`.
   - In the settings of the **Email** sign-in provider set the shortest password to 8, and leave "Confirm email" on.

**5. Tell the launcher.** On GitHub, in this repository: **Settings > Secrets and variables > Actions > New repository secret**, twice:
   - `ACCOUNTS_URL`: the project address, like `https://abcdefghijklmnop.supabase.co`
   - `ACCOUNTS_KEY`: the **publishable** key (`sb_publishable_...`), from **Settings > API Keys**

   Never use a *secret* key (`sb_secret_...` or `service_role`): it opens everybody's data. The publish step refuses one, but keep it out of GitHub, files and messages anyway.

The next publish checks that the service answers and puts its address, signed, into the update feed. Launchers from 0.18 on then show **Settings > Account**. Publishing runs twice a day by itself; **Actions > publish > Run workflow** does it at once. If something is missing, the run says what, as a warning.

To switch accounts off again, remove the two secrets. Players keep everything on their computers.

## What is stored, and who can see it

| | |
|---|---|
| In the account | email, player name, picture, avatar, look of the launcher, friends list, trophies, game saves, and the private identity key friends know the player by |
| Never sent | messages, clips, the PIN, developer codes, party and screen settings, saves of beta builds |
| The password | goes to Supabase over an encrypted connection and is kept there only as a hash. The launcher never writes it down. It keeps a ticket in `account.cfg`, readable by the owner of the computer's login only, that signs the device in again |
| Who can read a save | the player, and technically you, because you own the project. The identity key would let somebody pose as that player to their friends, so protect your Supabase login with two-factor sign-in and share it with nobody |

You are the one keeping players' emails, so do what the law where you live asks for, such as a short privacy notice, and take care with children under 13. A player can delete their account and everything in it themselves, on the account page.

## How it behaves

- It saves after a game, when something changed (checked once a minute, never during a game) and on closing. It looks for news from other devices at the start and every ten minutes.
- If two devices both changed, it asks which one goes on. It never mixes them. What is replaced on a device is kept in the folder `before_account`.
- No internet, or a sleeping service: the player notices nothing, and it catches up later.
- A new password signs out all other devices.
- Signing out leaves everything on the computer. Somebody else who then makes an account on the same computer login starts with those things, so people who share a computer should each use their own login on it.
- A free project goes to sleep after about a week without use. The timer that publishes twice a day asks it something small each time, and warns in the run if it does not answer.

## Test it

`tests/accounts.sh` starts a real Supabase login server, its database layer and PostgreSQL on this machine and plays four devices against it: sign-up, wrong codes, forgotten passwords, two devices, both changed, no service, deleting. `tests/accounts_rules.py`, part of it, tries to get at other people's data. `tests/accounts_server.py` says what has to be installed.
