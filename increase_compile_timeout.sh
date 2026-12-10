echo 'db.users.updateMany({}, {$set: {"features.compileTimeout": 599}})' | docker exec -i overleafmongo mongosh --quiet localhost/sharelatex

