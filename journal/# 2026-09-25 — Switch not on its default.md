# 2026-09-25 — Switch not on its default IP

## What happened

I tried to log in to the TL-SG108E at its default address (192.168.0.1) to start setting it up, but it wouldn't load.

## How I noticed

I plugged only my PC into port 3, gave my PC a static IP of 192.168.0.10, and browsed to http://192.168.0.1. The page never loaded.

## What I checked

- My PC's static IP and subnet were set correctly (192.168.0.10 / 255.255.255.0)
- The cable and port lights were on, so the link was up
- The switch still didn't respond at 192.168.0.1

## Root cause

The switch had been used before, so it still had someone else's configuration on it. It wasn't using the default IP anymore, so there was nothing at 192.168.0.1 for me to connect to.

## Fix

Factory reset the switch using the reset button. After that it went back to 192.168.0.1 with the default login (admin/admin). I logged in, set a new password, and continued the setup.

## What I learned

- A used switch keeps its old IP and password. Resetting it first is the fastest way to start clean.
- TP-Link's Easy Smart Configuration Utility can find the switch on the network and show its current IP, which would have told me where it was without a reset.