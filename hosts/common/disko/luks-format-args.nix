# Creation policy only. XTS uses two keys: 512 bits total selects AES-256-XTS.
[
  "--type luks2"
  "--cipher aes-xts-plain64"
  "--key-size 512"
  "--hash sha512"
  "--pbkdf argon2id"
  "--iter-time 5000"
  "--use-random"
]
