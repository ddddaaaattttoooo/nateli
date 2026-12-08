# Sourced by runit stage 1.
# Better performance for apps using tcmalloc (CachyOS thp.conf; Void has no tmpfiles.d at boot).
[ -w /sys/kernel/mm/transparent_hugepage/defrag ] && echo defer+madvise > /sys/kernel/mm/transparent_hugepage/defrag
# Passwordless sudo from the settings app never survives a reboot.
rm -f /etc/sudoers.d/90-nateli-nopasswd
