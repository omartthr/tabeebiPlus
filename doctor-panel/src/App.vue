<template>
  <template v-if="isAuthRoute">
    <router-view />
  </template>
  <template v-else>
    <liquid-glass class="app" :backdrop="glassBackdrop" dim=".08">
      <div class="app-layout">
        <Sidebar />
        <main class="main" id="page-main">
          <router-view v-slot="{ Component, route: currentRoute }">
            <Transition name="panel-page">
              <component :is="Component" :key="currentRoute.path" />
            </Transition>
          </router-view>
        </main>
      </div>
    </liquid-glass>
  </template>
</template>

<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue'
import { useRoute } from 'vue-router'
import Sidebar from '@/components/layout/Sidebar.vue'
import { buildDoctorBackdrop } from '@/assets/buildDoctorBackdrop'

const route = useRoute()
const glassBackdrop = ref('/backdrops/welcome_hero.png')
let desktopBackdrop: string | null = null
let disposed = false

function updateBackdrop() {
  glassBackdrop.value = window.innerWidth <= 600
    ? '/backdrops/welcome_hero.png'
    : desktopBackdrop ?? '/backdrops/welcome_hero.png'
}

onMounted(async () => {
  window.addEventListener('resize', updateBackdrop, { passive: true })
  try {
    const url = await buildDoctorBackdrop()
    if (disposed) URL.revokeObjectURL(url)
    else {
      desktopBackdrop = url
      updateBackdrop()
    }
  } catch (error) {
    console.warn('Doctor backdrop could not be prepared.', error)
  }
})
onUnmounted(() => {
  disposed = true
  window.removeEventListener('resize', updateBackdrop)
  if (desktopBackdrop) URL.revokeObjectURL(desktopBackdrop)
})
const isAuthRoute = computed(() =>
  route.path.startsWith('/auth') || route.path === '/'
)
</script>
