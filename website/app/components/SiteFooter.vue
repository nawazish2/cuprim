<template>
  <footer class="border-t border-[var(--line)] py-7 sm:py-9">
    <div class="wrap flex flex-col items-start justify-between gap-4 sm:flex-row sm:items-center">
      <div class="flex items-center gap-2.5">
        <CupLogo :size="22" class="rounded-[6px]" />
        <span class="text-[0.96rem] font-semibold tracking-[-0.02em]">Cuprim</span>
        <span class="text-[0.78rem] text-[var(--muted)]">Created by Nawazish · © 2026</span>
      </div>
      <nav class="flex flex-wrap items-center gap-4" aria-label="Footer">
        <a :href="SITE.github" class="text-[0.86rem] text-[var(--muted)] no-underline transition hover:text-[var(--ink)]" target="_blank" rel="noopener noreferrer">GitHub</a>
        <a :href="SITE.releases" class="text-[0.86rem] text-[var(--muted)] no-underline transition hover:text-[var(--ink)]" target="_blank" rel="noopener noreferrer">Releases</a>
        <a :href="SITE.license" class="text-[0.86rem] text-[var(--muted)] no-underline transition hover:text-[var(--ink)]" target="_blank" rel="noopener noreferrer">License (MIT)</a>
        <a href="#privacy" class="text-[0.86rem] text-[var(--muted)] no-underline transition hover:text-[var(--ink)]">Privacy</a>
      </nav>
    </div>
  </footer>
</template>

<script setup lang="ts">
import { SITE } from "~/utils/site"
</script>
