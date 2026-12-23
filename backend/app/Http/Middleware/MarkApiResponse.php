<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Marks every answer of the EngliSom API. The app only drops a saved offline
 * result when this mark is there. So an error from a wrong address or a
 * firewall (which has no mark) never deletes a learner's work.
 */
class MarkApiResponse
{
    public const HEADER = 'X-EngliSom-Api';

    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);
        $response->headers->set(self::HEADER, '1');

        return $response;
    }
}
