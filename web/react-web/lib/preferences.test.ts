import assert from 'node:assert/strict';
import { test } from 'node:test';
import { defaultPreferences, parsePreferences } from './preferences.ts';

test('missing or damaged storage gives the defaults', () => {
    for (const stored of [null, '', 'not json', 'null', '[]']) {
        assert.deepEqual(parsePreferences(stored), defaultPreferences);
    }
});

test('an invalid value is dropped and the valid ones are kept', () => {
    const parsed = parsePreferences(JSON.stringify({ theme: 'dark', timeZone: 'Mars/Base', duration: 7 }));
    assert.equal(parsed.theme, 'dark');
    assert.equal(parsed.timeZone, '');
    assert.equal(parsed.duration, 60);
});

test('REST is the protocol unless GraphQL was chosen', () => {
    assert.equal(parsePreferences(null).protocol, 'rest');
    assert.equal(parsePreferences('{"protocol":"soap"}').protocol, 'rest');
    assert.equal(parsePreferences('{"protocol":"graphql"}').protocol, 'graphql');
});
