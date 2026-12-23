/* Preloaded into Noctalia's PAM helper on distros other than NixOS: whatever
 * service it asks for, it gets "niri-noctalia" from CONFDIR. See
 * home-module.nix for why. */
#include <security/pam_appl.h>

int pam_start(const char *service, const char *user,
              const struct pam_conv *conv, pam_handle_t **pamh)
{
    (void)service;
    return pam_start_confdir("niri-noctalia", user, conv, CONFDIR, pamh);
}
