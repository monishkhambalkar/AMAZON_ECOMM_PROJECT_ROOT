# Vendor data ownership

PostgreSQL owns identity, vendor, product/SKU, price, inventory, subscription, payment ledger and order state. MySQL is a compatibility store only while legacy data is migrated. MongoDB owns flexible activity/audit/chat/import documents. Redis is never authoritative. Elasticsearch/OpenSearch is a rebuildable search index.

Use database-per-service, migrations and outbox events. Never join vendor and buyer databases; publish product, price and inventory events for buyer projections.
