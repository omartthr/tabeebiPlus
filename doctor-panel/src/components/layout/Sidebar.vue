<template>
  <div v-if="visible" class="sidebar-slot" :class="{ 'is-expanded': expanded }" @pointerenter="openSidebar" @pointerleave="closeSidebar" @focusin="openSidebar" @focusout="onFocusOut">
    <div class="sidebar-drawer" :class="{ 'is-expanded': expanded }">
  <aside class="sidebar">
    <div class="sb-brand">
      <div class="sb-logo">
        <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="rgba(255,255,255,0.9)" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
          <path d="M22 12h-4l-3 9L9 3l-3 9H2"/>
        </svg>
      </div>
      <div class="sb-brand-text">
        <div class="sb-name">tabeebi<span>+</span></div>
        <div class="sb-role">Doktor Paneli</div>
      </div>
    </div>

    <div class="sb-section-label">Çalışma alanı</div>
    <nav class="sb-nav">
      <RouterLink
        v-for="item in NAV"
        :key="item.href"
        :to="item.href"
        :title="item.label"
        :aria-label="item.label"
        :class="['sb-item', { active: isActive(item.href) }]"
        @mouseenter="warmRoute(item.href)"
        @focus="warmRoute(item.href)"
        @click="closeAfterNavigation"
      >
          <component :is="item.icon" :size="18" color="currentColor" />
          <span class="sb-label">{{ item.label }}</span>
          <span v-if="item.badgeKey === 'pending' && pendingBadge" class="badge-count">{{ pendingBadge }}</span>
      </RouterLink>
    </nav>

    <div class="sb-doctor">
      <AvatarComp :initials="initials" :hue="175" :size="38" :rounded="10" />
      <div class="sb-doctor-text">
        <div class="name">{{ fullName }}</div>
        <div class="sub">{{ specialty }}</div>
      </div>
    </div>
  </aside>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, computed } from 'vue'
import { useRoute } from 'vue-router'
import { IDash, ICal, IUsers, IDoc, IGraph, ISet } from '@/components/ui/icons'
import AvatarComp from '@/components/ui/AvatarComp.vue'
import { getDoctorSession, type DoctorSession } from '@/composables/useDoctor'
import { getPendingCountAction, prefetchPanelRoute } from '@/actions/doctorActions'

const ROUTE_CHUNKS: Record<string, () => Promise<unknown>> = {
  '/dashboard':  () => import('@/views/DashboardView.vue'),
  '/schedule':   () => import('@/views/ScheduleView.vue'),
  '/patients':   () => import('@/views/PatientsView.vue'),
  '/results':    () => import('@/views/ResultsView.vue'),
  '/statistics': () => import('@/views/StatisticsView.vue'),
  '/profile':    () => import('@/views/ProfileView.vue'),
}

const warmedChunks = new Set<string>()
function warmRoute(href: string) {
  if (!warmedChunks.has(href)) {
    warmedChunks.add(href)
    void ROUTE_CHUNKS[href]?.()
  }
  prefetchPanelRoute(href)
}

const NAV = [
  { href: '/dashboard', icon: IDash,  label: 'Gösterge Paneli', badgeKey: 'pending' },
  { href: '/schedule', icon: ICal, label: 'Randevu Takvimi' },
  { href: '/patients',  icon: IUsers, label: 'Hastalar' },
  { href: '/results',   icon: IDoc,   label: 'Sonuçlar' },
  { href: '/statistics', icon: IGraph, label: 'İstatistikler' },
  { href: '/profile',   icon: ISet,   label: 'Ayarlar' },
]

const route        = useRoute()
const visible      = computed(() => route.path !== '/' && !route.path.startsWith('/auth'))
const doctor       = ref<DoctorSession | null>(getDoctorSession())
const pendingBadge = ref<number | null>(null)
const expanded = ref(false)
const waitForPointerExit = ref(false)

function openSidebar() {
  if (!waitForPointerExit.value) expanded.value = true
}

function closeSidebar() {
  expanded.value = false
  waitForPointerExit.value = false
}

function closeAfterNavigation() {
  expanded.value = false
  waitForPointerExit.value = true
  ;(document.activeElement as HTMLElement | null)?.blur()
}

function onFocusOut(event: FocusEvent) {
  const next = event.relatedTarget
  if (!(next instanceof Node) || !(event.currentTarget as HTMLElement).contains(next)) {
    expanded.value = false
  }
}

function isActive(href: string) {
  if (href === '/dashboard') return route.path === href
  return route.path.startsWith(href)
}

const initials = computed(() => {
  if (!doctor.value) return '?'
  return ((doctor.value.name?.[0] ?? '') + (doctor.value.surname?.[0] ?? '')).toUpperCase()
})
const fullName  = computed(() => doctor.value ? `Dr. ${doctor.value.name} ${doctor.value.surname}` : '')
const specialty = computed(() => doctor.value?.specialty ?? '')

onMounted(() => {
  if (visible.value) {
    const doc = getDoctorSession()
    doctor.value = doc
    if (doc) {
      getPendingCountAction(doc.id, doc.doctors_id).then(({ count }) => {
        if (count > 0) pendingBadge.value = count
      })
      const preload = () => {
        for (const href of Object.keys(ROUTE_CHUNKS)) {
          if (href !== route.path && !warmedChunks.has(href)) {
            warmedChunks.add(href)
            void ROUTE_CHUNKS[href]()
          }
        }
      }
      const ric = (window as unknown as { requestIdleCallback?: (cb: () => void, opts?: { timeout: number }) => void }).requestIdleCallback
      if (typeof ric === 'function') {
        ric(preload, { timeout: 2000 })
      } else {
        setTimeout(preload, 1200)
      }
    }
  }
})
</script>
