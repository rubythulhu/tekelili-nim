## Use pkg-config to find libpq cross-platform
{.passL: gorge("pkg-config --libs libpq").}
{.passC: gorge("pkg-config --cflags libpq").}
{.passL: "-Wl,-rpath,/opt/homebrew/opt/libpq/lib -framework Security -L/opt/homebrew/opt/gettext/lib -lintl -L/opt/homebrew/opt/openssl@3/lib -lssl -lcrypto -lgssapi_krb5 -lm -lldap_r".}