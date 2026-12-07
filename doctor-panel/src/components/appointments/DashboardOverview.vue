<template>
  <section class="overview-grid fade-up" aria-label="Randevu özeti">
    <div glass class="panel trend-panel">
      <div class="trend-head">
        <div>
          <div class="panel-title">Randevu trendi</div>
          <div class="panel-sub">{{ range === 'week' ? 'Son 7 gün' : 'Son 30 gün' }} · {{ rangeTotal }} randevu</div>
        </div>
        <div class="view-toggle" aria-label="Grafik aralığı">
          <button :class="{ active: range === 'week' }" @click="range = 'week'">7 gün</button>
          <button :class="{ active: range === 'month' }" @click="range = 'month'">30 gün</button>
        </div>
      </div>
      <div class="trend-chart" role="img" :aria-label="`Seçili dönemde ${rangeTotal} randevu`">
        <svg viewBox="0 0 700 240" preserveAspectRatio="none" aria-hidden="true">
          <defs>
            <linearGradient id="visit-area" x1="0" x2="0" y1="0" y2="1">
              <stop offset="0%" stop-color="#348dff" stop-opacity=".36" />
              <stop offset="100%" stop-color="#348dff" stop-opacity="0" />
            </linearGradient>
          </defs>
          <path v-for="y in [36, 92, 148, 204]" :key="y" :d="`M 12 ${y} H 688`" class="chart-gridline" />
          <path :d="areaPath" fill="url(#visit-area)" />
          <path :d="linePath" class="chart-line" />
          <circle :cx="lastPoint.x" :cy="lastPoint.y" r="5" class="chart-endpoint" />
        </svg>
      </div>
      <div class="trend-axis"><span>{{ firstLabel }}</span><span>{{ middleLabel }}</span><span>Bugün</span></div>
    </div>
    <div class="overview-side">
      <div glass class="panel completion-panel">
        <div class="panel-title">Günlük tamamlanma</div>
        <div class="panel-sub">Bugünkü randevularınız</div>
        <div class="completion-body">
          <div class="completion-ring" :style="{ '--percent': `${completionPercent}%` }">
            <div><strong>{{ completionPercent }}%</strong><span>tamamlandı</span></div>
          </div>
          <div class="completion-numbers"><strong>{{ completed }} / {{ total }}</strong><span>muayene tamamlandı</span></div>
        </div>
      </div>
      <div glass class="panel flow-panel">
        <div class="panel-title">Klinik akışı</div>
        <div class="panel-sub">Bugünkü durum dağılımı</div>
        <div v-for="item in flow" :key="item.label" class="flow-row">
          <span class="flow-label"><i :class="item.tone" />{{ item.label }}</span>
          <strong>{{ item.value }}</strong>
        </div>
        <RouterLink to="/schedule" class="flow-link">Takvimi görüntüle <span aria-hidden="true">→</span></RouterLink>
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
import { computed, ref } from 'vue'

const props = defineProps<{
  appointments: { dateKey: string; status: string }[]
  total: number
  pending: number
  completed: number
}>()

const range = ref<'week' | 'month'>('week')
const dayCount = computed(() => range.value === 'week' ? 7 : 30)
const series = computed(() => {
  const today = new Date()
  const counts = new Map<string, number>()
  for (const appointment of props.appointments) {
    counts.set(appointment.dateKey, (counts.get(appointment.dateKey) ?? 0) + 1)
  }
  return Array.from({ length: dayCount.value }, (_, index) => {
    const date = new Date(today.getFullYear(), today.getMonth(), today.getDate() - dayCount.value + index + 1)
    const key = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`
    return { label: date.toLocaleDateString('tr-TR', { day: 'numeric', month: 'short' }), value: counts.get(key) ?? 0 }
  })
})
const rangeTotal = computed(() => series.value.reduce((sum, day) => sum + day.value, 0))
const maxValue = computed(() => Math.max(1, ...series.value.map(day => day.value)))
const points = computed(() => series.value.map((day, index) => ({
  x: 12 + (676 * index) / Math.max(1, series.value.length - 1),
  y: 204 - (day.value / maxValue.value) * 160,
})))
const linePath = computed(() => points.value.map((point, index) => `${index ? 'L' : 'M'} ${point.x} ${point.y}`).join(' '))
const areaPath = computed(() => `${linePath.value} L 688 204 L 12 204 Z`)
const lastPoint = computed(() => points.value[points.value.length - 1] ?? { x: 688, y: 204 })
const firstLabel = computed(() => series.value[0]?.label ?? '')
const middleLabel = computed(() => series.value[Math.floor(series.value.length / 2)]?.label ?? '')
const completionPercent = computed(() => props.total ? Math.round((props.completed / props.total) * 100) : 0)
const flow = computed(() => [
  { label: 'Onay bekleyen', value: props.pending, tone: 'amber' },
  { label: 'Tamamlanan', value: props.completed, tone: 'green' },
  { label: 'Diğer randevular', value: Math.max(0, props.total - props.pending - props.completed), tone: 'blue' },
])
</script>
