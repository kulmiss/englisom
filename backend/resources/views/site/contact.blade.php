{{-- How to reach us. Set both on the admin Settings page. --}}
@php
    $email = App\Models\Setting::get('support_email');
    $whatsapp = App\Models\Setting::get('whatsapp_number');
@endphp
<ul>
    @if ($email)
        <li>Email: <a href="mailto:{{ $email }}">{{ $email }}</a></li>
    @endif
    @if ($whatsapp)
        <li>WhatsApp: <a href="https://wa.me/{{ preg_replace('/\D/', '', $whatsapp) }}">{{ $whatsapp }}</a></li>
    @endif
    <li>App: Akoon (Profile) &rarr; Hagaajinta (Settings) &rarr; Caawimo</li>
</ul>
