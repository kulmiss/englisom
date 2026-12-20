{{-- Phone-style preview of a lesson. Inline styles use the EngliSom colors. --}}
@php
    $items = $lesson->items()->orderBy('sort_order')->get();
@endphp
<div style="display:flex;justify-content:center;">
    <div style="width:340px;height:640px;border:10px solid #14142B;border-radius:44px;background:#F6F5FB;overflow-y:auto;padding:20px;font-family:'Plus Jakarta Sans',sans-serif;">
        <div style="font-size:11px;font-weight:700;letter-spacing:.8px;color:#62627C;text-transform:uppercase;">
            {{ $lesson->unit->title_so ?: $lesson->unit->title }}
        </div>
        <div style="font-size:24px;font-weight:800;color:#14142B;margin:4px 0 16px;">
            {{ $lesson->title_so ?: $lesson->title }}
        </div>

        @forelse ($items as $item)
            <div style="background:#fff;border:1px solid #E6E4F0;border-radius:20px;padding:16px;margin-bottom:12px;box-shadow:0 10px 24px rgba(20,20,43,.10);">
                @if ($item->image_path)
                    <img src="{{ Storage::disk('public')->url($item->image_path) }}" alt="" style="width:100%;height:140px;object-fit:contain;border-radius:14px;background:#ECEBF4;margin-bottom:10px;">
                @endif
                <div style="font-size:20px;font-weight:800;color:#14142B;">{{ $item->english }}</div>
                <div style="font-size:15px;font-weight:600;color:#62627C;">{{ $item->somali }}</div>
                @if ($item->pronunciation_so)
                    <div style="display:inline-block;margin-top:6px;padding:2px 10px;border-radius:12px;background:#EEEBFF;color:#4335C9;font-size:13px;font-weight:700;">
                        {{ $item->pronunciation_so }}
                    </div>
                @endif
                @if ($item->example_en)
                    <div style="margin-top:10px;font-size:13px;color:#14142B;font-weight:600;">{{ $item->example_en }}</div>
                    <div style="font-size:13px;color:#62627C;">{{ $item->example_so }}</div>
                @endif
                @if ($item->audio_path)
                    <audio controls preload="none" src="{{ Storage::disk('public')->url($item->audio_path) }}" style="width:100%;margin-top:10px;height:32px;"></audio>
                @else
                    <div style="margin-top:8px;font-size:11px;font-weight:700;color:#D93A4A;">NO AUDIO YET</div>
                @endif
                @if ($item->status->value === 'draft')
                    <div style="margin-top:6px;font-size:11px;font-weight:700;color:#62627C;">DRAFT</div>
                @endif
            </div>
        @empty
            <div style="color:#62627C;">This lesson has no words yet.</div>
        @endforelse
    </div>
</div>
