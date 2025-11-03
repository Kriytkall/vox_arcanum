const { onUpdate } = require("firebase-functions/v2/database");
const admin = require("firebase-admin");

admin.initializeApp();
const firestore = admin.firestore();

/**
 * Cloud Function (v2) que é acionada quando o status de um utilizador muda no Realtime Database.
 * Sincroniza o status (online/offline) com o documento do utilizador no Firestore.
 */
exports.onUserStatusChanged = onUpdate("/status/{uid}", async (event) => {
  // O `event.data.after.val()` contém os dados que foram escritos no Realtime Database.
  const status = event.data.after.val();
  const uid = event.params.uid;

  if (!status) {
    console.log(`Status nulo para ${uid}, a ignorar.`);
    return null;
  }

  console.log(`Status alterado para ${status.isOnline} para o utilizador ${uid}`);

  // Refere-se ao documento do utilizador no Firestore.
  const userDocRef = firestore.doc(`/Utilizadores/${uid}`);

  try {
    // Atualiza o documento no Firestore com o novo status.
    return await userDocRef.update({
      isOnline: status.isOnline,
      lastSeen: status.lastSeen, // Usamos o timestamp do RTDB.
    });
  } catch (error) {
    console.error(
      `Falha ao atualizar o Firestore para o utilizador ${uid}:`,
      error
    );
    return null;
  }
});