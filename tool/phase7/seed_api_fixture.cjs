// Creates disposable records only in the isolated phase-7 database.
// Run through the QA environment documented in docs/pruebas-fase-7.md.
const path = require('node:path');
const fs = require('node:fs');
const { createRequire } = require('node:module');
const backend = process.env.PHASE7_BACKEND_ROOT;
if (!backend) throw new Error('PHASE7_BACKEND_ROOT is required');
const db = new URL(process.env.DATABASE_URL || '');
if (db.hostname !== '127.0.0.1' || db.port !== '15432' || db.pathname !== '/guia_phase7') {
  throw new Error('Refusing to seed a database other than isolated guia_phase7:15432');
}
const requireBackend = createRequire(path.join(backend, 'package.json'));
requireBackend('ts-node').register({ transpileOnly: true, project: path.join(backend, 'tsconfig.json') });
const { PrismaClient } = requireBackend('@prisma/client');
const { createSalesWorld, createTestStore, createTestUser, seedOffer } = requireBackend(path.join(backend, 'test/utils/sales-fixtures.ts'));
const prisma = new PrismaClient();
(async () => {
  if (process.argv[2] === '--wait-contact') {
    const mongo = new URL(process.env.MONGO_URL || '');
    if (mongo.hostname !== '127.0.0.1' || mongo.port !== '27027' || mongo.pathname !== '/guia_phase7') throw new Error('Contact wait requires isolated MongoDB');
    const mongoose = requireBackend('mongoose');
    await mongoose.connect(process.env.MONGO_URL);
    try {
      const deadline = Date.now() + 10000;
      while (Date.now() < deadline) {
        const click = await mongoose.connection.collection('provider_contact_clicks').findOne({userId:process.argv[3],providerUserId:process.argv[4]});
        if (click) { console.log('Queued contact persisted.'); return; }
        await new Promise(resolve => setTimeout(resolve, 50));
      }
      throw new Error('Contact queue did not persist the click within 10 seconds');
    } finally { await mongoose.disconnect(); }
  }
  const password = 'Phase7-local-only-2026';
  const world = await createSalesWorld(prisma);
  const store = await createTestStore(prisma, 'QA fase 7 Tienda', password);
  await prisma.store.update({where:{id:store.id},data:{hasDelivery:true}});
  const buyer = await createTestUser(prisma, 'QA fase 7 Cliente', 'CONSUMER', password);
  const dual = await createTestStore(prisma, 'QA fase 7 Cuenta dual', password);
  const workshop = await prisma.mechanicProfile.create({ data: {
    userId: dual.userId, isWorkshop: true, verified: true,
    identificationId: (await prisma.identification.create({data: {prefix:'J',number:`qa7-${Date.now()}`}})).id,
  }});
  const inquiry = await seedOffer(prisma, world, {
    buyerId: buyer.id, store, status: 'INQUIRY', quantity: 2,
  });
  await seedOffer(prisma, world, {
    buyerId: buyer.id, store, status: 'DELIVERED', quantity: 1, unitPrice: 30,
    boughtAt: new Date(), deliveredAt: new Date(),
  });
  const dualSale = await seedOffer(prisma, world, {
    buyerId: buyer.id, store: dual, status: 'DELIVERED', unitPrice:20,
    boughtAt:new Date(), deliveredAt:new Date(),
  });
  const fixture = {
    password, store: {id:store.userId,email:store.email},
    buyer: {id:buyer.id,email:buyer.email}, dual: {id:dual.userId,email:dual.email,workshopId:workshop.id},
    requestId: inquiry.request.id, offerId: inquiry.offer.id,
    conversationId: inquiry.conversation.id, dualOfferId:dualSale.offer.id,
  };
  fs.writeFileSync(process.env.PHASE7_FIXTURE_PATH, JSON.stringify(fixture), {mode:0o600});
  console.log('Isolated phase-7 fixture prepared (no credentials printed).');
})().finally(() => prisma.$disconnect());
