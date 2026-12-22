<template>
  <header class="hero relative overflow-x-clip pb-8 pt-8 sm:pb-12 sm:pt-12">
    <div
      class="pointer-events-none absolute inset-x-0 top-0 z-0 h-[420px]"
      aria-hidden="true"
      style="
        background:
          radial-gradient(580px 300px at 78% 0%, color-mix(in srgb, var(--accent) 7%, transparent), transparent 68%),
          radial-gradient(480px 280px at 8% 10%, color-mix(in srgb, var(--ink) 3%, transparent), transparent 65%);
      "
    />
    <div class="wrap relative z-[1]">
      <div class="hero-grid">
        <div class="hero-copy reveal">
          <CupLogo :size="44" class="mb-4 rounded-[11px] shadow-[0_10px_28px_-18px_rgba(24,27,23,0.45)]" />
          <h1 class="hero-title">
            Know which AI tool<br />
            runs out next
          </h1>
          <p class="hero-lead">
            Antigravity, Claude, Codex, Cursor, and Grok — live in the Mac menu bar. Local only. No telemetry.
          </p>
          <div class="hero-actions">
            <a :href="SITE.releasesLatest" class="btn btn-lg" target="_blank" rel="noopener noreferrer">
              <AppleMark class="size-[15px] shrink-0 opacity-95" />
              Download Cuprim
            </a>
            <a :href="SITE.github" class="btn btn-text" target="_blank" rel="noopener noreferrer">
              GitHub
              <span class="sr-only"> (opens in a new tab)</span>
            </a>
          </div>
          <p class="hero-meta">Free · Apple Silicon · macOS 26+ · MIT</p>
        </div>
        <div class="hero-visual">
          <MacBookDemo />
        </div>
      </div>
    </div>
  </header>
</template>

<script setup lang="ts">
import { SITE } from "~/utils/site"
</script>

<style scoped>
.hero-grid {
  display: grid;
  gap: 20px;
  align-items: center;
}

.hero-title {
  margin: 0 0 10px;
  max-width: 16ch;
  font-size: clamp(2rem, 4.4vw, 3.05rem);
  font-weight: 600;
  letter-spacing: -0.035em;
  line-height: 1.04;
}

.hero-lead {
  margin: 0 0 18px;
  max-width: 38ch;
  font-size: clamp(0.96rem, 1.5vw, 1.05rem);
  line-height: 1.45;
  color: var(--muted);
}

.hero-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-bottom: 10px;
}

.hero-meta {
  margin: 0;
  font-size: 0.82rem;
  font-weight: 500;
  color: color-mix(in srgb, var(--muted) 78%, transparent);
}

@media (min-width: 900px) {
  .hero-grid {
    grid-template-columns: minmax(0, 0.92fr) minmax(0, 1.08fr);
    gap: 36px;
  }
}
</style>
