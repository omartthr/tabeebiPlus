<template>
  <aside v-if="visible" glass class="sidebar">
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
      <RouterLink v-for="item in NAV" :key="item.href" :to="item.href" :title="item.label" :aria-label="item.label" :class="['sb-item', { active: isActive(item.href) }]">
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
</template>

<script setup lang="ts">
import { ref, onMounted, computed } from 'vue'
import { useRoute } from 'vue-router'
import { IDash, ICal, IUsers, IDoc, IGraph, ISet } from '@/components/ui/icons'
import AvatarComp from '@/components/ui/AvatarComp.vue'
import { getDoctorSession, type DoctorSession } from '@/composables/useDoctor'
import { getPendingCountAction } from '@/actions/doctorActions'

const NAV = [
  { href: '/dashboard', icon: IDash,  label: 'Gösterge Paneli', badgeKey: 'pending' },
  { href: '/schedule', icon: ICal, label: 'Randevu Takvimi' },
  { href: '/patients',  icon: IUsers, label: 'Hastalar' },
  { href: '/results',   icon: IDoc,   label: 'Sonuçlar' },
  { href: '/statistics', icon: IGraph, label: 'İstatistikler' },
  { href: '/profile',   icon: ISet,   label: 'Ayarlar' },
]

const visible      = ref(false)
const doctor       = ref<DoctorSession | null>(null)
const pendingBadge = ref<number | null>(null)
const route        = useRoute()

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
  const path = window.location.pathname
  const isPanel = !path.startsWith('/auth') && path !== '/'
  visible.value = isPanel
  if (isPanel) {
    const doc = getDoctorSession()
    doctor.value = doc
    if (doc) {
      getPendingCountAction(doc.id, doc.doctors_id).then(({ count }) => {
        if (count > 0) pendingBadge.value = count
      })
    }
  }
})
</script>
