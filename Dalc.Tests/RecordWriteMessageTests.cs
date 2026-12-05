using System;
using Dalc.RecordWriting;
using Entities;
using Logic;
using NUnit.Framework;
namespace Dalc.Tests
{
    public class RecordWriteMessageTests
    {
        [Test]
        public void LaterEntryReportsHistoricalCountWithoutClaimingItIsTheRequestedAction()
        {
            var db = new MemoryWriteDatabase();
            var date = new DateTime(2026,11,10);
            db.Records.AddRange(new[] {
                new Record {Id=1,Date=date.AddDays(-1),Total=30,OperationId=8,UserId=1,LotId=1,CategoryId=1,Activo=1},
                new Record {Id=2,Date=date,Total=10,OperationId=14,UserId=1,LotId=1,CategoryId=1,Activo=1},
                new Record {Id=3,Date=date,Total=30,OperationId=5,UserId=1,LotId=1,CategoryId=1,Activo=1}
            });
            var writer = new RecordWriter(db.Open, () => date.AddDays(10));
            var result = writer.Create(new Record {Date=date.AddDays(1),Total=5,OperationId=8,UserId=1,LotId=1,CategoryId=1});
            var message = RecordWriteMessages.Describe(result, new RecordWriteMessageContext("LOTE_FICTICIO", "Terneros"));
            Assert.That(message, Is.EqualTo(
                "No se pudo guardar el cambio. La cronología propuesta contiene una operación en conflicto.\n\n" +
                "El conteo en conflicto no coincide con el stock al cierre de esa fecha. El stock calculado es 20 y el conteo informado es 30.\n" +
                "Fecha: 10/11/2026\nOperación: Conteo\nLote: LOTE_FICTICIO\nCategoría: Terneros"));
            Assert.That(message, Does.Not.Contain("No se puede guardar el conteo").And.Not.Contain("dejaría inválida").And.Not.Contain("posterior"));
            Assert.That(db.Saves, Is.Zero); Assert.That(db.Commits, Is.Zero);
            Assert.That(db.Records.Count, Is.EqualTo(3));
        }
        [TestCase(17,"Antidiarreico")][TestCase(5,"Conteo")]
        public void RetroactiveConflictMessageShowsSafeDetails(int operation,string label)
        {
            var db=new MemoryWriteDatabase();
            var date=new DateTime(2026,11,6);
            db.Records.Add(new Record{Id=1,Date=date,Total=35,OperationId=8,UserId=1,LotId=1,CategoryId=1,Activo=1});
            db.Records.Add(new Record{Id=2,Date=date.AddDays(7),Total=35,OperationId=operation,UserId=1,LotId=1,CategoryId=1,Activo=1});
            var writer=new RecordWriter(db.Open,()=>date.AddDays(14));
            var result=writer.Create(new Record{Date=date.AddDays(4),Total=12,OperationId=14,UserId=1,LotId=1,CategoryId=1});
            var message=RecordWriteMessages.Describe(result);
            Assert.That(message,Does.Contain("operación en conflicto").And.Contain("13/11/2026").And.Contain(label).And.Contain("23").And.Contain("35"));
            Assert.That(message,Does.Not.Contain("Exception").And.Not.Contain("SQL"));
        }
    }
}
