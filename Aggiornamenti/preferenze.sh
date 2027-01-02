plutil -insert SUFeedURL -string "$PAVO_FEED" "$plist"
plutil -insert SUPublicEDKey -string "$PAVO_ED_KEY" "$plist"
for key in SUEnableAutomaticChecks SUAutomaticallyUpdate SUVerifyUpdateBeforeExtraction SURequireSignedFeed; do
    plutil -insert "$key" -bool YES "$plist"
done
for key in SUAllowsPackageUpdates SUAllowsKeyRotationBeforeExtraction SUEnableSystemProfiling; do
    plutil -insert "$key" -bool NO "$plist"
done
plutil -insert SUScheduledCheckInterval -integer 86400 "$plist"
