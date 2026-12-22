<template>
  <nav class="nav sticky top-0 z-50 px-3 pt-3 sm:px-4 sm:pt-4" aria-label="Primary">
    <div class="nav-pill mx-auto flex h-[52px] max-w-[960px] items-center justify-between gap-3 rounded-full px-3 sm:px-4">
      <a href="#top" class="flex min-w-0 shrink-0 items-center gap-2 no-underline sm:gap-2.5">
        <CupLogo :size="26" class="shrink-0 rounded-[7px] shadow-[0_2px_8px_-4px_rgba(0,0,0,0.3)]" />
        <span class="text-[1rem] font-semibold tracking-tight text-[var(--ink)] sm:text-[1.06rem]">
          Cuprim
        </span>
      </a>

      <div class="hidden items-center gap-6 md:flex">
        <a
          v-for="link in links"
          :key="link.href"
          :href="link.href"
          class="nav-link text-[0.88rem] font-medium no-underline transition-colors"
        >
          {{ link.label }}
        </a>
      </div>

      <a
        :href="SITE.releasesLatest"
        class="btn btn-nav shrink-0 !rounded-full !px-3.5 !py-1.5 !text-[0.86rem] sm:!px-4 sm:!text-[0.88rem]"
        target="_blank"
        rel="noopener noreferrer"
      >
        <AppleMark class="size-[12px] shrink-0 opacity-95" />
        <span class="hidden sm:inline">Download Cuprim</span>
        <span class="sm:hidden">Download</span>
        <span class="sr-only"> (opens in a new tab)</span>
      </a>
    </div>
  </nav>
</template>

<script setup lang="ts">
import { SITE } from "~/utils/site"

const links = [
  { href: "#glance", label: "Glance" },
  { href: "#providers", label: "Providers" },
  { href: "#privacy", label: "Privacy" },
  { href: "#install", label: "Install" },
  { href: "#faq", label: "FAQ" },
] as const
</script>

<style scoped>
.nav {
  background: transparent;
  isolation: isolate;
}

.nav-pill {
  background: rgba(250, 251, 249, 0.9);
  border: 1px solid rgba(24, 27, 23, 0.08);
  box-shadow:
    0 1px 0 rgba(255, 255, 255, 0.95) inset,
    0 10px 30px -16px rgba(24, 27, 23, 0.25);
  backdrop-filter: blur(18px) saturate(1.3);
  -webkit-backdrop-filter: blur(18px) saturate(1.3);
}

.nav-link {
  color: var(--muted);
}

.nav-link:hover {
  color: var(--ink);
}
</style>
