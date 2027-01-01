@extends('site.layout')
@section('title', 'Delete your EngliSom account')
@section('content')
    <h1>Tirtir akoonkaaga EngliSom</h1>
    <ol>
        <li>Fur app-ka EngliSom oo tag <strong>Akoon</strong>.</li>
        <li>Fur <strong>Hagaajinta</strong>.</li>
        <li>Riix <strong>Tirtir akoonka</strong>, kadibna <strong>Dir codsiga</strong>.</li>
    </ol>
    <p>App-ka ma haysatid? Nagala soo xiriir halkan, oo noo sheeg email-ka akoonkaaga:</p>
    @include('site.contact')
    <hr>
    <div lang="en">
        <h1>Delete your EngliSom account</h1>
        <ol>
            <li>Open the EngliSom app and go to <strong>Akoon</strong> (Profile).</li>
            <li>Open <strong>Hagaajinta</strong> (Settings).</li>
            <li>Tap <strong>Tirtir akoonka</strong> (Delete account), then <strong>Dir codsiga</strong> (Send request).</li>
        </ol>
        <p>No app any more? Contact us with the email of your account:</p>
        @include('site.contact')
        <h2>What is deleted</h2>
        <p>Your name, email, progress, points, streak, starred words and phone ids. We check each request by hand first.</p>
        <h2>What is kept</h2>
        <p>The record of EngliSom Plus payments and your deletion request, because we need them for our accounts.</p>
    </div>
@endsection
