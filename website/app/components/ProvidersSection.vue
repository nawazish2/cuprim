<template>
  <section id="providers" class="section section--product">
    <div class="wrap providers-grid">
      <img
        class="providers-shot reveal"
        src="/cuprim-providers.webp"
        width="600"
        height="500"
        alt="The Cuprim dashboard's provider tab bar and a Cursor usage card"
        loading="lazy"
        decoding="async"
      >
      <div class="reveal d2">
        <div class="section-eyebrow">Providers</div>
        <h2 class="section-title section-title--left">Five tools. One glance.</h2>
        <p class="section-lead section-lead--left mt-3">
          Cuprim reads the sign-in already on this Mac. It never creates an account with us.
        </p>
        <ol class="statement-list providers-list" aria-label="Supported providers">
          <li v-for="provider in PROVIDER_DETAILS" :key="provider.name" class="statement-row provider-row">
            <img
              :src="provider.icon"
              alt=""
              width="20"
              height="20"
              class="provider-icon"
              :class="{ 'is-claude': provider.id === 'claude' }"
            >
            <div>
              <div class="statement-title">{{ provider.name }}</div>
              <div class="statement-body">{{ provider.detail }}</div>
            </div>
          </li>
        </ol>
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
const PROVIDER_DETAILS = [
  { id: "antigravity", name: "Antigravity", icon: "/provider-icons/antigravity.svg", detail: "Live quota pools and reset windows read locally." },
  { id: "claude", name: "Claude Code", icon: "/provider-icons/claude.svg", detail: "Session and weekly limits, from Claude Code or Desktop." },
  { id: "codex", name: "Codex", icon: "/provider-icons/codex.svg", detail: "Session and weekly limits from the Codex CLI." },
  { id: "cursor", name: "Cursor", icon: "/provider-icons/cursor.svg", detail: "Auto, API, and total usage in one detail view. Optional in Settings." },
  { id: "grok", name: "Grok", icon: "/provider-icons/grok.svg", detail: "Billing-period credit usage. Optional in Settings." },
]
</script>

<style scoped>
.providers-grid {
  display: grid;
  gap: 24px;
}

.providers-list {
  margin-top: 20px;
  max-width: none;
}

.provider-row {
  display: flex;
  align-items: flex-start;
  gap: 14px;
}

.provider-icon {
  margin-top: 3px;
  width: 20px;
  height: 20px;
  flex-shrink: 0;
  filter: brightness(0);
}

.provider-icon.is-claude {
  filter: brightness(0) saturate(100%) invert(56%) sepia(83%) saturate(1874%) hue-rotate(349deg) brightness(98%) contrast(97%);
}

.providers-shot {
  display: block;
  width: 100%;
  height: auto;
  border-radius: 16px;
  border: 1px solid var(--line-soft);
  box-shadow: 0 24px 48px -20px rgb(0 0 0 / 22%);
  mask-image: linear-gradient(to bottom, black 88%, transparent 100%);
}

@media (min-width: 900px) {
  .providers-grid {
    grid-template-columns: minmax(0, 0.9fr) minmax(0, 1.1fr);
    align-items: center;
    gap: 48px;
  }
}
</style>
