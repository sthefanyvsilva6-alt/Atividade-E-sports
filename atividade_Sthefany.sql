-- 3. MISSÃO 1 — RECONHECIMENTO DA ARENA
-- Execute consultas SQL para descobrir:
-- A) Quantos jogadores estão inscritos em cada campeonato?
-- B) Qual campeonato já está com todas as vagas ocupadas?
-- C) Qual campeonato está com o prazo vencido, mas ainda aparece como ABERTO?
-- D) Quantas vagas ainda existem na Copa Zero Build?
-- Apresente os resultados de forma organizada. Você pode utilizar SELECT, JOIN, COUNT e GROUP BY.
USE desafio_esports_2026;

-- A) Quantos jogadores estão inscritos em cada campeonato?
SELECT c.nome, COUNT(i.id) AS inscritos
FROM campeonatos c
LEFT JOIN inscricoes i ON c.id = i.campeonato_id
GROUP BY c.id, c.nome;

-- B) Qual campeonato está lotado?
SELECT c.nome, COUNT(i.id) AS inscritos, c.limite_vagas
FROM campeonatos c
JOIN inscricoes i ON c.id = i.campeonato_id
GROUP BY c.id, c.nome, c.limite_vagas
HAVING COUNT(i.id) = c.limite_vagas;

-- C) Qual campeonato está com o prazo vencido?
SELECT nome, inscricoes_ate, status
FROM campeonatos
WHERE inscricoes_ate < NOW()
AND status = 'ABERTO';

-- D) Quantas vagas ainda existem na Copa Zero Build?
SELECT c.nome,
c.limite_vagas - COUNT(i.id) AS vagas_restantes
FROM campeonatos c
LEFT JOIN inscricoes i ON c.id = i.campeonato_id
WHERE c.id = 1
GROUP BY c.id, c.nome, c.limite_vagas;


-- 4. MISSÃO 2 — REGISTRO AUTOMÁTICO DE INSCRIÇÕES
-- A organização precisa de um histórico das novas inscrições.
-- Crie uma TRIGGER chamada trg_historico_inscricao que seja executada automaticamente depois de cada INSERT na tabela inscricoes.
-- Ela deverá registrar na tabela historico_inscricoes:
-- o ID da inscrição criada;
-- o ID do campeonato;
-- o ID do jogador;
-- a ação INSCRICAO_CRIADA.

DELIMITER //
CREATE TRIGGER trg_historico_inscricao
AFTER INSERT ON inscricoes
FOR EACH ROW
BEGIN
    INSERT INTO historico_inscricoes
    (inscricao_id, campeonato_id, jogador_id, acao)
    VALUES
    (NEW.id, NEW.campeonato_id, NEW.jogador_id,
    'INSCRICAO_CRIADA');
END //
DELIMITER ;

-- 5. MISSÃO 3 — PROTEÇÃO DAS VAGAS
-- Crie uma segunda TRIGGER chamada trg_validar_inscricao, executada antes de cada INSERT na tabela inscricoes.
-- Ela deve impedir a inscrição quando ocorrer qualquer uma destas situações:
-- o campeonato já atingiu seu limite de participantes;
-- o campeonato está com status ENCERRADO;
-- a data-limite de inscrição já passou.

DELIMITER //
CREATE TRIGGER trg_validar_inscricao
BEFORE INSERT ON inscricoes
FOR EACH ROW
BEGIN
    DECLARE total INT;
    DECLARE vagas INT;
    DECLARE prazo DATETIME;
    DECLARE situacao VARCHAR(20);

    SELECT COUNT(*) INTO total
    FROM inscricoes
    WHERE campeonato_id = NEW.campeonato_id;

    SELECT limite_vagas, inscricoes_ate, status
    INTO vagas, prazo, situacao
    FROM campeonatos
    WHERE id = NEW.campeonato_id;

    IF total >= vagas THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Campeonato lotado!';

    ELSEIF situacao = 'ENCERRADO' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Campeonato encerrado!';

    ELSEIF prazo < NOW() THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Prazo de inscricao encerrado!';
    END IF;
END //

DELIMITER ;
-- 6. MISSÃO 4 — INSCRIÇÃO CONFIRMADA
-- O jogador CaioNext (ID 25) quer entrar na Copa Zero Build (campeonato ID 1).
-- Tarefas:
-- Inicie uma transação.
-- Cadastre a inscrição do jogador.
-- Verifique o novo registro na tabela inscricoes.
-- Confira se o histórico foi registrado automaticamente.
-- Confirme a transação com COMMIT.
-- Consulte novamente as tabelas para verificar se a inscrição foi mantida.

START TRANSACTION;

INSERT INTO inscricoes (campeonato_id, jogador_id)
VALUES (1, 25);

SELECT * FROM inscricoes WHERE jogador_id = 25;

SELECT * FROM historico_inscricoes WHERE jogador_id = 25;

COMMIT;

SELECT * FROM inscricoes WHERE jogador_id = 25;

SELECT * FROM historico_inscricoes WHERE jogador_id = 25;

SELECT * FROM inscricoes
WHERE jogador_id = 25;

SELECT * FROM historico_inscricoes
WHERE jogador_id = 25;

-- 7. MISSÃO 5 — DESISTÊNCIA ANTES DA CONFIRMAÇÃO
-- A jogadora Letz (ID 26) inicia uma inscrição na Arena de Duplas (campeonato ID 3), mas desiste antes de confirmar.
-- Tarefas:
-- Inicie uma nova transação.
-- Cadastre a inscrição.
-- Consulte a inscrição e o histórico criados.
-- Execute ROLLBACK.
-- Verifique se tanto a inscrição quanto o registro automático de histórico foram desfeitos.

START TRANSACTION
INSERT INTO inscricoes (campeonato_id, jogador_id)
VALUES (3, 26);

SELECT * FROM inscricoes WHERE jogador_id = 26;

SELECT * FROM historico_inscricoes WHERE jogador_id = 26;

ROLLBACK;

SELECT * FROM inscricoes WHERE jogador_id = 26;

SELECT * FROM historico_inscricoes WHERE jogador_id = 26;

SELECT * FROM inscricoes
WHERE jogador_id = 26;

SELECT * FROM historico_inscricoes
WHERE jogador_id = 26;
-- 8. MISSÃO 6 — SAVEPOINT: DUAS INSCRIÇÕES, UMA DESISTÊNCIA
-- A Copa Zero Build recebe mais duas solicitações:
-- PedrinXP (ID 27) quer participar.
-- SosoGG (ID 28) também quer participar, mas desiste antes da confirmação final.
-- Tarefas:
-- Inicie uma transação.
-- Cadastre PedrinXP no campeonato ID 1.
-- Crie um SAVEPOINT depois da primeira inscrição.
-- Cadastre SosoGG no mesmo campeonato.
-- Desfaça apenas a segunda inscrição com ROLLBACK TO SAVEPOINT.
-- Confirme a primeira inscrição com COMMIT.
-- Verifique o resultado nas tabelas inscricoes e historico_inscricoes.

START TRANSACTION;

INSERT INTO inscricoes (campeonato_id, jogador_id)
VALUES (1, 27);

SAVEPOINT primeira_inscricao;

INSERT INTO inscricoes (campeonato_id, jogador_id)
VALUES (1, 28);

ROLLBACK TO SAVEPOINT primeira_inscricao;

COMMIT;

SELECT * FROM inscricoes
WHERE jogador_id IN (27, 28);

SELECT * FROM historico_inscricoes
WHERE jogador_id IN (27, 28);


-- 9. MISSÃO 7 — TESTES DE INTEGRIDADE
-- Agora tente executar as seguintes operações, que devem ser rejeitadas pelo banco:

-- Teste A: inscrever GabsX (ID 29) na Liga Tática (campeonato ID 4), que está lotada.
-- Teste B: inscrever LaraWin (ID 30) na Copa Relâmpago (campeonato ID 5), cujo prazo de inscrições já terminou.

-- Para cada teste, registre a mensagem apresentada pelo MySQL e confira se nenhuma inscrição indevida foi salva.

-- teste A:
INSERT INTO inscricoes (campeonato_id, jogador_id)
VALUES (4, 29);

SELECT * FROM inscricoes WHERE jogador_id = 29;

-- teste B:
INSERT INTO inscricoes (campeonato_id, jogador_id)
VALUES (5, 30);

SELECT * FROM inscricoes WHERE jogador_id = 30;


-- 10. MISSÃO 8 — ENCERRAMENTO AUTOMÁTICO
-- A organização deseja encerrar automaticamente os campeonatos cujo prazo de inscrição já passou.
-- Crie um EVENT chamado ev_encerrar_inscricoes que:
-- execute aproximadamente 1 minuto após sua criação;
-- atualize o status para ENCERRADO apenas dos campeonatos com prazo vencido que ainda estejam ABERTO;
-- não altere os campeonatos cujos prazos ainda não terminaram.
-- Antes de criar o EVENT, consulte a configuração event_scheduler.
-- Se você não tiver permissão para criar ou executar eventos, documente o problema, apresente o SQL do EVENT e demonstre manualmente o comando UPDATE correspondente. Não altere as permissões do servidor sem autorização do professor.

CREATE EVENT ev_encerrar_inscricoes
ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 1 MINUTE
DO
UPDATE campeonatos
SET status = 'ENCERRADO'
WHERE inscricoes_ate < NOW()
AND status = 'ABERTO';

SHOW VARIABLES LIKE 'event_scheduler';


SELECT * FROM campeonatos;

-- 11. REFLEXÃO FINAL
-- A) Por que o histórico criado por uma TRIGGER também desaparece quando a inscrição é desfeita com ROLLBACK?
-- Porque o histórico e a inscrição são feitos juntos,  quando desfazemos a inscrição, o histórico também desaparece.

-- B) Qual é a diferença entre ROLLBACK e ROLLBACK TO SAVEPOINT?
-- O comando ROLLBACK desfaz tudo e o comando ROLLBACK TO SAVEPOINT desfaz apenas o que foi feito depois do ponto salvo.

-- C) Por que um EVENT é mais adequado que uma TRIGGER para encerrar campeonatos por data?
-- Porque o EVENT executa tarefas automaticamente em um horário programado, sem precisar de alguém para fazer isso.