# Generate key pair

```bash
gpg --full-generate-key
```

# List keys

```bash
gpg --list-keys # public
gpg --list-secret-keys # private
```

# Export keys

To export in ASCII, add -a

```bash
gpg --export KEYID # public
gpg --export-secret-keys KEYID # private
```

# Update secret key password

```bash
gpg --change-passphrase KEYID
```

# Import a secret or public key, then sign it to trust

```bash
gpg --import file.key # will prompt for password if it is secret key and is encrypted
gpg --list-keys # look for the new KEYID
gpg --quick-lsign-key KEYID # sign with non-exportable signature to trust
```

# Encrypt via public keys

```bash
gpg -e -r KEYID1 -r KEYID2 -r KEYID3 file.txt # encrypt. add -a to print ASCII instead of creating a blob file
gpg -d file.txt.gpg # to decrypt
```

# Encrypt file via passphrase

```bash
gpg -c --passphrase 'SECRET PASSWORD' file
```

For pipes, add --batch and redirect the output

```bash
pg_dump DBNAME | xz | gpg --batch -c --passphrase 'SECRET PASSWORD' > dump.sql.gpg
```

