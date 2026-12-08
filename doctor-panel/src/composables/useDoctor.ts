import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { getDoctorByPhone, clearAuthToken } from '@/actions/doctorActions'
import { DEV_SKIP_DOCTOR_LOGIN } from '@/config/devPreview'

export type DoctorSession = {
  id: string
  doctors_id?: string | null
  phone: string
  name: string
  surname: string
  specialty: string
  clinic_name?: string | null
  location_address?: string | null
  location_lat?: number | null
  location_lng?: number | null
  status: 'pending' | 'approved' | 'rejected'
}

const SESSION_KEY = 'tabeebi_doctor_session'

const previewDoctor: DoctorSession = {
  id: 'dev-preview', phone: '', name: 'Önizleme', surname: '',
  specialty: 'Yerel geliştirme', clinic_name: 'Doktor paneli önizlemesi',
  status: 'approved',
}

export function getDoctorSession(): DoctorSession | null {
  try {
    if (!DEV_SKIP_DOCTOR_LOGIN && !localStorage.getItem('tabeebi_doctor_token')) return null
    const raw = localStorage.getItem(SESSION_KEY)
    if (raw) {
      const session = JSON.parse(raw) as DoctorSession
      if (!DEV_SKIP_DOCTOR_LOGIN && session.id === previewDoctor.id) return null
      return session
    }
    return DEV_SKIP_DOCTOR_LOGIN ? previewDoctor : null
  } catch {
    return DEV_SKIP_DOCTOR_LOGIN ? previewDoctor : null
  }
}

export function setDoctorSession(s: DoctorSession) {
  localStorage.setItem(SESSION_KEY, JSON.stringify(s))
}

export function clearDoctorSession() {
  localStorage.removeItem(SESSION_KEY)
  clearAuthToken()
}

export function useRequireDoctor() {
  const session = getDoctorSession()
  const doctor  = ref<DoctorSession | null>(session)
  const loading = ref(false)
  const router  = useRouter()

  // Temporary local preview: keep the original authentication block below intact.
  if (DEV_SKIP_DOCTOR_LOGIN) return { doctor, loading }

  onMounted(async () => {
    if (!session) {
      router.replace('/auth/login')
      return
    }

    const doc = await getDoctorByPhone(session.phone)
    const error = doc ? null : 'Not found'

    // On network error keep cached session alive so the UI stays usable offline.
    if (error && !error.startsWith('HTTP 4')) {
      return
    }

    // 401 / 403 / 404 → session no longer valid
    if (error || !doc) {
      clearDoctorSession()
      router.replace('/auth/login')
      return
    }

    const fresh: DoctorSession = {
      id:               doc.id,
      doctors_id:       doc.doctors_id ?? null,
      phone:            session.phone,
      name:             doc.name,
      surname:          doc.surname,
      specialty:        doc.specialty,
      clinic_name:      doc.clinic_name ?? null,
      location_address: doc.location_address ?? null,
      location_lat:     doc.location_lat ?? null,
      location_lng:     doc.location_lng ?? null,
      status:           doc.status,
    }
    setDoctorSession(fresh)

    if (doc.status !== 'approved') {
      router.replace('/auth/pending')
    } else {
      doctor.value  = fresh
      loading.value = false
    }
  })

  return { doctor, loading }
}
