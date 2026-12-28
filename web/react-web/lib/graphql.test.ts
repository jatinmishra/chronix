import assert from 'node:assert/strict';
import { test } from 'node:test';
import { createGraphqlService } from './graphql.ts';

const service = (reply: unknown, { token = 'token' as string | null, status = 200 } = {}) => {
    const sent: { headers: Record<string, string>; body: { query: string; variables?: Record<string, unknown> } }[] = [];
    let signedOut = 0;
    globalThis.fetch = async (_, init) => {
        sent.push({ headers: init?.headers as Record<string, string>, body: JSON.parse(String(init?.body)) });
        return new Response(JSON.stringify(reply), { status });
    };
    const api = createGraphqlService({ url: 'http://test/graphql', getToken: () => token, onUnauthorized: () => signedOut++ });
    return { api, sent, signedOut: () => signedOut };
};

test('nulls are dropped, so the shape matches REST', async () => {
    const { api, sent } = service({ data: { guests: [{ id: '1', name: 'Grace', phone: null }] } });
    assert.deepEqual(await api.getGuests(), [{ id: '1', name: 'Grace' }]);
    assert.equal(sent[0].headers.Authorization, 'Bearer token');
});

test('only the fields of the input type are sent', async () => {
    const { api, sent } = service({ data: { createGuest: { id: '1' } } });
    await api.createGuest({ name: 'Grace', email: 'grace@example.com', id: 'extra' } as never);
    assert.deepEqual(sent[0].body.variables, { input: { name: 'Grace', email: 'grace@example.com' } });
});

test('a rejected token signs out and reports the server message', async () => {
    const reply = { data: null, errors: [{ message: 'Unauthorized', extensions: { code: 'UNAUTHENTICATED' } }] };
    const signedIn = service(reply);
    await assert.rejects(signedIn.api.getProfile(), /Unauthorized/);
    assert.equal(signedIn.signedOut(), 1);

    const anonymous = service(reply, { token: null });
    await assert.rejects(anonymous.api.login({ email: 'a@example.com', password: 'wrong' }));
    assert.equal(anonymous.signedOut(), 0);
});

test('a server without GraphQL gives its own error', async () => {
    const { api } = service({ error: true, reason: 'Not Found' }, { status: 404 });
    await assert.rejects(api.getEvents(), /Not Found/);
});
