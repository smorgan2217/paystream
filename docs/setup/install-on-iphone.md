# Putting PayStream on your iPhone or iPad

One time, about 15 minutes. Nothing here asks for a password in chat.

## Part 1. The Mac

1. Open **Xcode**. In the menu, choose **Xcode > About Xcode**. It must say 26 or later. If not, update it from the App Store.
2. Choose **Xcode > Settings > Accounts**. Your Apple ID should be listed with your developer team. If not, press **+** and sign in.
3. Open **Terminal** and run these, one at a time:

   ```
   mkdir -p ~/Paystream && cd ~/Paystream
   git init
   git remote add origin https://github.com/smorgan2217/paystream.git
   git pull origin main
   git branch -M main
   git branch -u origin/main
   open PayStream.xcodeproj
   ```

   The project lives in the **Paystream** folder in your home folder. If `git pull` says files "would be overwritten", nothing was changed: move those files out of the folder and run `git pull origin main` again.

   Xcode opens with App, UITests and two packages in the list on the left.

## Part 2. The iPhone

1. Connect it to the Mac with a cable and unlock it. If it asks, tap **Trust**.
2. On the iPhone, open **Settings > Privacy & Security > Developer Mode** and turn it on. The phone restarts. (Already on if you have run Coparent from Xcode.)

## Part 3. Install

1. At the top of the Xcode window, make sure the scheme says **PayStream**, then choose your iPhone beside it.
2. Press the **Run** button (the triangle), or Command-R. The first build takes a few minutes.
3. If Xcode shows a signing error, click **PayStream** at the top of the left list, then the **PayStream** target, then **Signing & Capabilities**, and choose your team.
4. PayStream opens on the phone with two made-up accounts.

**Check for the old app:** if the earlier PayStream is still on the phone, you should now see **two** PayStream icons. If there is only one, stop and tell me: it would mean both use the same ID.

## Part 4. Later versions

1. In Terminal: `cd ~/Paystream && git pull`
2. In Xcode: press **Run**.
3. On the phone: **Settings > About** shows the new version, and **First opened** has not changed.
