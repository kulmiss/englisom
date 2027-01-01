@extends('site.layout')
@section('title', 'Privacy policy - EngliSom')
@section('content')
    <h1>Siyaasadda asturnaanta</h1>
    <p>Waxaan kaydinnaa oo keliya xogta uu app-ku u baahan yahay: magacaaga iyo email-kaaga Google, horumarkaaga waxbarasho, iyo xogta fariimaha taleefankaaga. Xogtaada ma iibinno, xayeysiisna ma leh. Akoonkaaga waad <a href="/delete-account">tirtiri kartaa</a> mar kasta. Faahfaahinta oo Ingiriisi ah hoos ka akhri.</p>
    <hr>
    <div lang="en">
        <h1>Privacy policy</h1>
        <p class="muted">Last updated: 23 December 2026</p>
        <p>This policy is about the EngliSom Android app and this website.</p>

        <h2>What we collect</h2>
        <ul>
            <li><strong>Account:</strong> your name, email address and Google account id, from Google when you sign in. You can change the name in the app.</li>
            <li><strong>Learning:</strong> finished lessons, answers, points, streak, starred words, daily goal, reminder time, time zone and why you learn English.</li>
            <li><strong>Phone:</strong> the app version and a push notification id from Firebase, so we can send messages.</li>
            <li><strong>What you send us:</strong> word error reports and account deletion requests.</li>
            <li><strong>EngliSom Plus:</strong> the plan, payment method, reference and dates. We never see your PIN or bank details.</li>
        </ul>

        <h2>Why we use it</h2>
        <p>To save your progress, to let you continue on another phone, to plan your reviews, to send reminders and news, to give you EngliSom Plus, and to fix mistakes in lessons.</p>

        <h2>Who gets it</h2>
        <p>We do not sell your data and we show no ads. We use Google Sign-In and Firebase Cloud Messaging (both from Google) and a hosting company that stores our database. If you contact us on WhatsApp, WhatsApp's own policy applies.</p>

        <h2>How long we keep it</h2>
        <p>Until you delete your account. After that, your account and learning data are deleted. We keep the record of Plus payments, because we need it for our accounts. Copies in backups are removed when the backups are replaced.</p>

        <h2>Your choices</h2>
        <ul>
            <li>See and change your name, goal and reminder in the app.</li>
            <li>Turn off notifications in your phone's settings.</li>
            <li><a href="/delete-account">Delete your account</a>.</li>
        </ul>

        <h2>Safety</h2>
        <p>The app talks to our server over an encrypted connection (https).</p>

        <h2>Children</h2>
        <p>EngliSom is for people aged 13 and over. If a younger child has an account, contact us and we will delete it.</p>

        <h2>Changes</h2>
        <p>If this policy changes, the new version is on this page with a new date.</p>

        <h2>Contact</h2>
        @include('site.contact')
    </div>
@endsection
