<template>
  <div ref="rootRef" :class="['glass-select', { open, compact }]">
    <button
      ref="triggerRef"
      type="button"
      class="glass-select-trigger"
      :aria-expanded="open"
      aria-haspopup="listbox"
      @click="toggle"
      @keydown.esc="close"
    >
      <span class="glass-select-val">
        <span v-if="selected?.badge" class="glass-select-badge">{{ selected.badge }}</span>
        <span :class="['glass-select-text', { placeholder: !selected }]">
          {{ selected ? selected.label : placeholder }}
        </span>
      </span>
      <svg class="glass-select-chev" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
        <path d="M6 9l6 6 6-6" />
      </svg>
    </button>

    <Teleport to="body">
      <Transition :name="openUp ? 'glass-pop-up' : 'glass-pop'">
        <div
          v-if="open"
          ref="menuRef"
          class="glass-select-menu glass-portal-menu"
          :style="menuStyle"
          role="listbox"
        >
          <template v-if="groups?.length">
            <div v-for="group in groups" :key="group.label" class="glass-select-group">
              <div class="glass-select-group-label">{{ group.label }}</div>
              <button
                v-for="opt in group.options"
                :key="opt.value"
                type="button"
                role="option"
                :aria-selected="opt.value === modelValue"
                :class="['glass-select-option', { selected: opt.value === modelValue }]"
                @click="choose(opt.value)"
              >
                <span class="glass-select-opt-main">
                  <span>{{ opt.label }}</span>
                  <span v-if="opt.hint" class="glass-select-opt-hint">{{ opt.hint }}</span>
                </span>
                <ICheck v-if="opt.value === modelValue" :size="15" class="glass-select-check" />
              </button>
            </div>
          </template>
          <template v-else>
            <button
              v-for="opt in options ?? []"
              :key="opt.value"
              type="button"
              role="option"
              :aria-selected="opt.value === modelValue"
              :class="['glass-select-option', { selected: opt.value === modelValue }]"
              @click="choose(opt.value)"
            >
              <span class="glass-select-opt-main">
                <span v-if="opt.badge" class="glass-select-badge">{{ opt.badge }}</span>
                <span>{{ opt.label }}</span>
                <span v-if="opt.hint" class="glass-select-opt-hint">{{ opt.hint }}</span>
              </span>
              <ICheck v-if="opt.value === modelValue" :size="15" class="glass-select-check" />
            </button>
          </template>
        </div>
      </Transition>
    </Teleport>
  </div>
</template>

<script setup lang="ts">
import { computed, nextTick, onMounted, onUnmounted, ref } from 'vue'
import { ICheck } from '@/components/ui/icons'

export interface GlassOption {
  value: string
  label: string
  badge?: string
  hint?: string
}

export interface GlassOptionGroup {
  label: string
  options: GlassOption[]
}

const props = withDefaults(defineProps<{
  modelValue: string
  options?: GlassOption[]
  groups?: GlassOptionGroup[]
  placeholder?: string
  compact?: boolean
}>(), {
  placeholder: 'Seçiniz…',
  compact: false,
})

const emit = defineEmits<{ 'update:modelValue': [value: string] }>()

const open = ref(false)
const openUp = ref(false)
const rootRef = ref<HTMLElement | null>(null)
const triggerRef = ref<HTMLElement | null>(null)
const menuRef = ref<HTMLElement | null>(null)
const menuStyle = ref<Record<string, string>>({})

const allOptions = computed<GlassOption[]>(() =>
  props.groups?.length
    ? props.groups.flatMap(g => g.options)
    : (props.options ?? [])
)

const selected = computed(() =>
  allOptions.value.find(o => o.value === props.modelValue) ?? null
)

function updatePosition() {
  const el = triggerRef.value
  if (!el) return
  const rect = el.getBoundingClientRect()
  const margin = 12
  const gap = 8
  const spaceBelow = window.innerHeight - rect.bottom - margin
  const spaceAbove = rect.top - margin
  const preferredMax = 260

  const shouldFlipUp = spaceBelow < 210 && spaceAbove > spaceBelow
  openUp.value = shouldFlipUp

  const maxH = Math.max(140, Math.min(preferredMax, (shouldFlipUp ? spaceAbove : spaceBelow) - gap))
  const width = props.compact ? Math.max(rect.width, 190) : rect.width
  const left = Math.min(Math.max(margin, rect.left), window.innerWidth - width - margin)

  menuStyle.value = shouldFlipUp
    ? {
        position: 'fixed',
        left: `${left}px`,
        bottom: `${window.innerHeight - rect.top + gap}px`,
        top: 'auto',
        width: `${width}px`,
        maxHeight: `${maxH}px`,
      }
    : {
        position: 'fixed',
        left: `${left}px`,
        top: `${rect.bottom + gap}px`,
        bottom: 'auto',
        width: `${width}px`,
        maxHeight: `${maxH}px`,
      }
}

async function toggle() {
  if (open.value) {
    close()
    return
  }
  updatePosition()
  open.value = true
  await nextTick()
  updatePosition()
}

function close() {
  open.value = false
}

function choose(value: string) {
  emit('update:modelValue', value)
  close()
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
