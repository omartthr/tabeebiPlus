<template>
  <div ref="rootRef" :class="['glass-date', { open }]">
    <button
      ref="triggerRef"
      type="button"
      class="glass-select-trigger glass-date-trigger"
      :aria-expanded="open"
      aria-haspopup="dialog"
      @click="toggle"
      @keydown.esc="close"
    >
      <span :class="['glass-select-text', { placeholder: !displayValue }]">
        {{ displayValue || placeholder }}
      </span>
      <ICal :size="16" class="glass-date-icon" />
    </button>

    <Teleport to="body">
      <Transition :name="openUp ? 'glass-pop-up' : 'glass-pop'">
        <div
          v-if="open"
          ref="menuRef"
          class="glass-date-popover glass-portal-menu"
          :style="menuStyle"
          role="dialog"
          aria-label="Tarih seçici"
        >
          <div class="glass-date-head">
            <button
              v-if="mode === 'day'"
              type="button"
              class="glass-date-nav"
              aria-label="Önceki ay"
              @click="shiftMonth(-1)"
            >
              <IChevL :size="15" />
            </button>
            <div class="glass-date-pills">
              <button
                type="button"
                :class="['glass-date-pill', { active: mode === 'month' }]"
                @click="mode = mode === 'month' ? 'day' : 'month'"
              >
                {{ MONTHS_LONG[viewMonth] }}
              </button>
              <button
                type="button"
                :class="['glass-date-pill', { active: mode === 'year' }]"
                @click="openYearMode"
              >
                {{ viewYear }}
              </button>
            </div>
            <button
              v-if="mode === 'day'"
              type="button"
              class="glass-date-nav"
              aria-label="Sonraki ay"
              @click="shiftMonth(1)"
            >
              <IChevR :size="15" />
            </button>
          </div>

          <Transition name="glass-cal-view" mode="out-in">
            <!-- Year Picker -->
            <div v-if="mode === 'year'" key="year" ref="yearGridRef" class="glass-date-years">
              <button
                v-for="y in years"
                :key="y"
                type="button"
                :data-year="y"
                :class="['glass-date-cell', { selected: y === viewYear }]"
                @click="selectYear(y)"
              >
                {{ y }}
              </button>
            </div>

            <!-- Month Picker -->
            <div v-else-if="mode === 'month'" key="month" class="glass-date-months">
              <button
                v-for="(m, idx) in MONTHS_SHORT"
                :key="m"
                type="button"
                :class="['glass-date-cell', { selected: idx === viewMonth }]"
                @click="selectMonth(idx)"
              >
                {{ m }}
              </button>
            </div>

            <!-- Day Picker -->
            <div v-else key="day" class="glass-date-calendar">
              <div class="glass-date-weekdays">
                <span v-for="d in WEEKDAYS" :key="d">{{ d }}</span>
              </div>
              <div class="glass-date-days">
                <span v-for="n in leadingBlanks" :key="`b-${n}`" class="glass-date-blank" />
                <button
                  v-for="day in daysInMonth"
                  :key="day"
                  type="button"
                  :class="['glass-date-day', { selected: isSelected(day), today: isToday(day) }]"
                  @click="selectDay(day)"
                >
                  {{ day }}
                </button>
              </div>
            </div>
          </Transition>

          <div class="glass-date-foot">
            <button type="button" class="glass-date-foot-btn" @click="clearDate">Temizle</button>
            <button type="button" class="glass-date-foot-btn primary" @click="close">Kapat</button>
          </div>
        </div>
      </Transition>
    </Teleport>
  </div>
</template>

<script setup lang="ts">
import { computed, nextTick, onMounted, onUnmounted, ref } from 'vue'
import { ICal, IChevL, IChevR } from '@/components/ui/icons'

const MONTHS_LONG = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
]
const MONTHS_SHORT = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara']
const WEEKDAYS = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pa']

const props = withDefaults(defineProps<{
  modelValue: string
  placeholder?: string
  minYear?: number
  maxYear?: number
}>(), {
  placeholder: 'GG.AA.YYYY',
  minYear: 1940,
  maxYear: new Date().getFullYear(),
})

const emit = defineEmits<{ 'update:modelValue': [value: string] }>()

const open = ref(false)
const openUp = ref(false)
const mode = ref<'day' | 'month' | 'year'>('day')
const rootRef = ref<HTMLElement | null>(null)
const triggerRef = ref<HTMLElement | null>(null)
const menuRef = ref<HTMLElement | null>(null)
const yearGridRef = ref<HTMLElement | null>(null)
const menuStyle = ref<Record<string, string>>({})

const today = new Date()
const parsed = computed(() => {
  if (!props.modelValue || !/^\d{4}-\d{2}-\d{2}$/.test(props.modelValue)) return null
  const [y, m, d] = props.modelValue.split('-').map(Number)
  return { y, m: m - 1, d }
})

const viewYear = ref(parsed.value?.y ?? 1995)
const viewMonth = ref(parsed.value?.m ?? 0)

const displayValue = computed(() => {
  if (!parsed.value) return ''
  const dd = String(parsed.value.d).padStart(2, '0')
  const mm = String(parsed.value.m + 1).padStart(2, '0')
  return `${dd}.${mm}.${parsed.value.y}`
})

const years = computed(() => {
  const list: number[] = []
  for (let y = props.maxYear; y >= props.minYear; y--) list.push(y)
  return list
})

const daysInMonth = computed(() => new Date(viewYear.value, viewMonth.value + 1, 0).getDate())
const leadingBlanks = computed(() => (new Date(viewYear.value, viewMonth.value, 1).getDay() + 6) % 7)

function isSelected(day: number) {
  return !!parsed.value && parsed.value.y === viewYear.value && parsed.value.m === viewMonth.value && parsed.value.d === day
}

function isToday(day: number) {
  return today.getFullYear() === viewYear.value && today.getMonth() === viewMonth.value && today.getDate() === day
}

function shiftMonth(delta: number) {
  let m = viewMonth.value + delta
  let y = viewYear.value
  if (m < 0) { m = 11; y-- }
  else if (m > 11) { m = 0; y++ }
  if (y < props.minYear || y > props.maxYear) return
  viewMonth.value = m
  viewYear.value = y
}

async function openYearMode() {
  mode.value = mode.value === 'year' ? 'day' : 'year'
  if (mode.value === 'year') {
    await nextTick()
    const activeEl = yearGridRef.value?.querySelector(`[data-year="${viewYear.value}"]`) as HTMLElement | null
    activeEl?.scrollIntoView({ block: 'center' })
  }
}

function selectYear(y: number) {
  viewYear.value = y
  mode.value = 'month'
}

function selectMonth(m: number) {
  viewMonth.value = m
  mode.value = 'day'
}

function selectDay(day: number) {
  const mm = String(viewMonth.value + 1).padStart(2, '0')
  const dd = String(day).padStart(2, '0')
  emit('update:modelValue', `${viewYear.value}-${mm}-${dd}`)
  close()
}

function clearDate() {
  emit('update:modelValue', '')
  close()
}

function updatePosition() {
  const el = triggerRef.value
  if (!el) return
  const rect = el.getBoundingClientRect()
  const margin = 12
  const gap = 8
  const popWidth = Math.min(296, window.innerWidth - margin * 2)
  const popHeight = 326
  const spaceBelow = window.innerHeight - rect.bottom - margin
  const spaceAbove = rect.top - margin

  const shouldFlipUp = spaceBelow < popHeight && spaceAbove > spaceBelow
  openUp.value = shouldFlipUp

  const left = Math.min(Math.max(margin, rect.left), window.innerWidth - popWidth - margin)
  menuStyle.value = shouldFlipUp
    ? {
        position: 'fixed',
        left: `${left}px`,
        bottom: `${window.innerHeight - rect.top + gap}px`,
        top: 'auto',
        width: `${popWidth}px`,
      }
    : {
        position: 'fixed',
        left: `${left}px`,
        top: `${rect.bottom + gap}px`,
        bottom: 'auto',
        width: `${popWidth}px`,
      }
}

async function toggle() {
  if (open.value) {
    close()
    return
  }
  if (parsed.value) {
    viewYear.value = parsed.value.y
    viewMonth.value = parsed.value.m
  }
  mode.value = 'day'
  updatePosition()
  open.value = true
  await nextTick()
  updatePosition()
}

function close() {
  open.value = false
}

function handleOutside(e: PointerEvent) {
  if (!open.value) return
  const target = e.target as Node
  if (rootRef.value?.contains(target) || menuRef.value?.contains(target)) return
  close()
}

function handleKey(e: KeyboardEvent) {
  if (e.key === 'Escape' && open.value) close()
}

function handleReposition() {
  if (open.value) updatePosition()
}

onMounted(() => {
  document.addEventListener('pointerdown', handleOutside)
  document.addEventListener('keydown', handleKey)
  window.addEventListener('resize', handleReposition, { passive: true })
  window.addEventListener('scroll', handleReposition, true)
})

onUnmounted(() => {
  document.removeEventListener('pointerdown', handleOutside)
  document.removeEventListener('keydown', handleKey)
  window.removeEventListener('resize', handleReposition)
  window.removeEventListener('scroll', handleReposition, true)
})
</script>
