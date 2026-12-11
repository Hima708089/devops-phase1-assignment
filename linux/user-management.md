# User Management

## Goal
Create separate groups and users for three teams.

## Create groups
```bash
sudo groupadd developers
sudo groupadd devops
sudo groupadd monitoring
```

## Create users
```bash
sudo useradd -m -s /bin/bash -G developers sonali
sudo useradd -m -s /bin/bash -G devops rohit
sudo useradd -m -s /bin/bash -G monitoring ankit
```
- `-m` creates a home folder
- `-s /bin/bash` sets the login shell
- `-G` adds the user to a group

## Verify
```bash
getent group developers devops monitoring
```
Output:
```
developers:x:1009:dev1,sonali
devops:x:1010:rohit,ops1
monitoring:x:1013:ankit,monitor1
```

## Why groups?
Permissions are given once to a group, so a new team member only needs to be added to it.

## Application service account
```bash
sudo useradd -r -s /usr/sbin/nologin appsvc
```
This account is for the application and cannot log in.
