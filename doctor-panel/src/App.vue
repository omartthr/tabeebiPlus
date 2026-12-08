<template>
  <template v-if="isAuthRoute">
    <liquid-glass class="auth-shell" :backdrop="glassBackdrop" dim=".08">
      <router-view v-slot="{ Component, route: currentRoute }">
        <Transition name="auth-page-fade" mode="out-in">
          <component :is="Component" :key="currentRoute.path" />
        </Transition>
      </router-view>
    </liquid-glass>
  </template>
  <template v-else>
    <liquid-glass class="app" :backdrop="glassBackdrop" dim=".08">
      <div class="app-layout">
        <Sidebar />
        <main class="main" id="page-main">
          <router-view v-slot="{ Component, route: currentRoute }">
            <Transition name="panel-page" mode="out-in">
              <KeepAlive :max="6">
                <component :is="Component" :key="currentRoute.path" />
              </KeepAlive>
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

const route = useRoute()
const glassBackdrop = ref('/backdrops/doctor-dashboard-v2.png')

function updateBackdrop() {
  glassBackdrop.value = window.innerWidth <= 600
    ? '/backdrops/welcome_hero.png'
    : '/backdrops/doctor-dashboard-v2.png'
}

onMounted(() => {
  updateBackdrop()
  window.addEventListener('resize', updateBackdrop, { passive: true })
})
onUnmounted(() => {
  window.removeEventListener('resize', updateBackdrop)
})
const isAuthRoute = computed(() =>
  route.path.startsWith('/auth') || route.path === '/'
)
</script>
