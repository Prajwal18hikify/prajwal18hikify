# AWS account safety checklist

Date started: 2026-12-12

## Root user (the email you signed up with)
- [x] Strong, unique password stored in a password manager
- [x] MFA turned on (authenticator app) on the account owner sign in
- [x] No access keys created for root
- [ ] Root is used only for rare account tasks, never for daily work

## Daily user
- [ ] IAM user created for daily work
- [ ] MFA turned on for that user
- [ ] Root is signed out; I sign in as the IAM user

## Money
- [x] Account plan chosen: Free plan
- [x] Budget created in AWS Budgets with an email alert
- [x] I know where to see my Free Tier credits

## Rules I follow
- Never put AWS keys in GitHub, screenshots, chats, or code.
- Delete anything I create for learning when I finish.
- If a key leaks: delete it in AWS first, then make a new one.