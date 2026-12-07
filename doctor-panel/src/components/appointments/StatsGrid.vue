<template>
  <div class="stats-grid fade-up">
    <div v-for="(s, i) in stats" :key="i" glass class="stat-card">
      <div class="stat-heading">
        <div class="stat-icon" :class="s.tone"><component :is="s.icon" :size="18" color="currentColor" :stroke="2" /></div>
        <div class="stat-title">{{ s.title }}</div>
      </div>
      <div class="stat-value">{{ s.value }}</div>
      <div class="stat-trend" :class="{ muted: s.isWait }">
        <IGraph v-if="s.isWait" :size="15" />
        <IUp v-else :size="15" />
        {{ s.trend }}
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { ICal, IClock, ICheck, ICash, IUp, IGraph } from '@/components/ui/icons'

const props = withDefaults(defineProps<{
  pendingCount?: number
  completedCount?: number
  totalToday?: number
  todayEarnings?: number
  yesterdayCount?: number
}>(), {
  pendingCount: 0, completedCount: 0, totalToday: 0, todayEarnings: 0, yesterdayCount: 0
})

const stats = computed(() => {
  const completionRate = props.totalToday > 0 ? Math.round((props.completedCount / props.totalToday) * 100) : 0
  const aptDiff = props.totalToday - props.yesterdayCount
  let aptTrend = 'Dün ile aynı'
  let aptTrendUp = true
  if (aptDiff > 0) { aptTrend = `${aptDiff} dünden fazla`; aptTrendUp = true }
  else if (aptDiff < 0) { aptTrend = `${Math.abs(aptDiff)} dünden az`; aptTrendUp = false }

  return [
    { title: 'BUGÜNKÜ RANDEVULAR', value: props.totalToday.toString(), trend: aptTrend, icon: ICal, tone: 'blue', trendUp: aptTrendUp },
    { title: 'ONAY BEKLEYEN', value: props.pendingCount.toString(), trend: props.pendingCount > 0 ? `${props.pendingCount} bekleyen randevu` : 'Tüm randevular yanıtlandı', icon: IClock, tone: 'amber', isWait: props.pendingCount === 0 },
    { title: 'TAMAMLANAN', value: `${props.completedCount}/${props.totalToday}`, trend: `%${completionRate} tamamlanma`, icon: ICheck, tone: 'green', trendUp: true },
    { title: 'BUGÜNKÜ KAZANÇ', value: props.todayEarnings > 0 ? (props.todayEarnings >= 1000 ? `${Math.round(props.todayEarnings/1000)}K IQD` : `${props.todayEarnings} IQD`) : '0 IQD', trend: props.todayEarnings > 0 ? 'Gerçekleşen net kazanç' : 'Henüz kazanç oluşmadı', icon: ICash, tone: 'violet', trendUp: props.todayEarnings > 0 },
  ]
})
</script>
