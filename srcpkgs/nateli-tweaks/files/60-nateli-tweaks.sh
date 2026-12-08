# Sourced by runit stage 1.
# Better performance for apps using tcmalloc (CachyOS thp.conf; Void has no tmpfiles.d at boot).
[ -w /sys/kernel/mm/transparent_hugepage/defrag ] && echo defer+madvise > /sys/kernel/mm/transparent_hugepage/defrag
