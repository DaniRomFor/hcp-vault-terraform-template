# Applications of team-b: encrypt/decrypt with the "payments" transit key.

path "transit/encrypt/payments" {
  capabilities = ["update"]
}

path "transit/decrypt/payments" {
  capabilities = ["update"]
}
