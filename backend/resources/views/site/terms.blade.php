@extends('site.layout')
@section('title', 'Terms - EngliSom')
@section('content')
    <h1>Shuruudaha isticmaalka</h1>
    <p>EngliSom waxaa loogu talagalay waxbarasho. Waa inaad ugu yaraan 13 jir tahay. Akoonkaaga ha la wadaagin dad kale, hana isku dayin inaad khiyaanayso nidaamka dhibcaha. EngliSom Plus gacanta ayaa lagu bixiyaa, wuuna dhammaadaa taariikhda lagu siiyay. Faahfaahinta oo Ingiriisi ah hoos ka akhri.</p>
    <hr>
    <div lang="en">
        <h1>Terms of use</h1>
        <p class="muted">Last updated: 23 December 2026</p>
        <h2>Using EngliSom</h2>
        <ul>
            <li>You must be 13 or older.</li>
            <li>Your account is for you only.</li>
            <li>Do not cheat, attack or copy the app or its lessons.</li>
            <li>We may block an account that breaks these terms.</li>
        </ul>
        <h2>EngliSom Plus</h2>
        <ul>
            <li>You contact us, pay, and we turn on Plus by hand.</li>
            <li>Plus ends on its end date. It does not renew by itself, and nothing is charged automatically.</li>
            <li>If something went wrong with a payment, contact us.</li>
        </ul>
        <h2>Points</h2>
        <p>Points (Dhibco), streaks and hearts are part of the game. They have no money value.</p>
        <h2>The lessons</h2>
        <p>We work to keep the lessons correct, but there can be mistakes. Please report them in the app. We may change lessons and features.</p>
        <h2>Contact</h2>
        @include('site.contact')
    </div>
@endsection
