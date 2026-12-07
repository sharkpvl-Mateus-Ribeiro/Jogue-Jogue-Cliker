--a
-- ============================
-- ESTADO DO JOGO
-- ============================
estado = "loading"

-- Loading
x1 = 0
x2 = 786
y = 200
velocidade = 150

-- ============================
-- CLICKER
-- ============================
pontos = 0
valorClique = 1
cliquesPorSegundo = 0
timerCPS = 0

-- Botão principal
botaoX = 300
botaoY = 200
botaoLargura = 0
botaoAltura = 0
botaoPressionado = false
tempoPressionado = 0

-- ============================
-- UPGRADES DINÂMICOS
-- ============================
local yBase = 100
local espacamento = 125

upgrades = {
    { img="upg1.png", tipo="clique", valor=1,  custo=15 },
    { img="upg2.png", tipo="auto",   valor=1,  custo=50 },
    { img="upg3.png", tipo="clique", valor=2,  custo=121 },
    { img="upg4.png", tipo="auto",   valor=3,  custo=300 },
    { img="upg5.png", tipo="clique", valor=10, custo=900 }
}

-- Sons
somClique = nil
somErro = nil
somCompra = nil

-- Scroll
scrollY = 0

-- JSON
json = require("dkjson")

-- ============================
-- SISTEMA DE SAVE / LOAD
-- ============================

function salvarJogo()
    local dados = {
        pontos = pontos,
        valorClique = valorClique,
        cliquesPorSegundo = cliquesPorSegundo,
        upgrades = {}
    }

    for i, up in ipairs(upgrades) do
        dados.upgrades[i] = { custo = up.custo }
    end

    love.filesystem.write("save.json", json.encode(dados))
end

function carregarJogo()
    if not love.filesystem.getInfo("save.json") then
        return
    end

    local conteudo = love.filesystem.read("save.json")
    local dados = json.decode(conteudo)

    pontos = dados.pontos or 0
    valorClique = dados.valorClique or 1
    cliquesPorSegundo = dados.cliquesPorSegundo or 0

    for i, up in ipairs(upgrades) do
        if dados.upgrades[i] then
            up.custo = dados.upgrades[i].custo
        end
    end
end

-- ============================
-- LOVE.LOAD
-- ============================

function love.load()
    carregarJogo()

    botao = love.graphics.newImage("botao.png")
    botaoLargura = botao:getWidth()
    botaoAltura = botao:getHeight()

    -- Carregar upgrades
    for i, up in ipairs(upgrades) do
        up.x = 70
        up.y = yBase + (i - 1) * espacamento
        up.escala = 0.5

        up.imgObj = love.graphics.newImage(up.img)
        up.largura = up.imgObj:getWidth() * up.escala
        up.altura  = up.imgObj:getHeight() * up.escala
    end

    -- Sons
    somClique = love.audio.newSource("click.mp3", "static")
    somErro   = love.audio.newSource("erro.mp3", "static")
    somCompra = love.audio.newSource("compra.mp3", "static")
end

-- ============================
-- LOVE.UPDATE
-- ============================

function love.update(dt)
    if estado == "loading" then
        if x1 + 50 < x2 - 50 then
            x1 = x1 + velocidade * dt
            x2 = x2 - velocidade * dt
        else
            estado = "jogo"
        end

        if y < 300 then
            y = y + (velocidade / 2) * dt
        end
    end

    if botaoPressionado then
        tempoPressionado = tempoPressionado - dt
        if tempoPressionado <= 0 then
            botaoPressionado = false
        end
    end

    -- Pontos automáticos
    if cliquesPorSegundo > 0 then
        timerCPS = timerCPS + dt
        if timerCPS >= 1 then
            pontos = pontos + cliquesPorSegundo
            timerCPS = 0
            salvarJogo()
        end
    end
end

-- ============================
-- SCROLL
-- ============================

function love.wheelmoved(x, y)
    scrollY = scrollY + y * 30
end

-- ============================
-- LOVE.MOUSEPRESSED
-- ============================

function love.mousepressed(mx, my, button)
    if estado ~= "jogo" or button ~= 1 then return end

    local myScroll = my - scrollY

    -- Clique no botão principal
    if mx >= botaoX and mx <= botaoX + botaoLargura and
       my >= botaoY and my <= botaoY + botaoAltura then
        
        pontos = pontos + valorClique
        botaoPressionado = true
        tempoPressionado = 0.12

        somClique:stop()
        somClique:play()

        salvarJogo()
    end

    -- Clique em upgrades
    for i, up in ipairs(upgrades) do
        if mx >= up.x and mx <= up.x + up.largura and
           myScroll >= up.y and myScroll <= up.y + up.altura then
            
            if pontos >= up.custo then
                pontos = pontos - up.custo

                if up.tipo == "clique" then
                    valorClique = valorClique + up.valor
                elseif up.tipo == "auto" then
                    cliquesPorSegundo = cliquesPorSegundo + up.valor
                end

                up.custo = math.floor(up.custo * 1.5)

                somCompra:stop()
                somCompra:play()

                salvarJogo()
            else
                somErro:stop()
                somErro:play()
            end
        end
    end
end

-- ============================
-- LOVE.DRAW
-- ============================

function love.draw()
    if estado == "loading" then
        love.graphics.clear(0.1, 0.1, 0.1)
        love.graphics.setColor(1, 1, 1)
        love.graphics.circle("fill", x1, y, 50)
        love.graphics.circle("fill", x2, y, 50)
        love.graphics.print("Carregando...", 350, 50)
        return
    end

    love.graphics.clear(0, 0.5, 0)
    love.graphics.setColor(1, 1, 1)

    -- Botão principal
    local escala = botaoPressionado and 0.92 or 1
    local botaoDesenhoX = botaoX + (botaoLargura * (1 - escala)) / 2
    local botaoDesenhoY = botaoY + (botaoAltura * (1 - escala)) / 2

    love.graphics.draw(botao, botaoDesenhoX, botaoDesenhoY, 0, escala, escala)
    love.graphics.print("Clique +" .. valorClique, botaoX, botaoY + botaoAltura + 10)

    -- Scroll
    love.graphics.push()
    love.graphics.translate(0, scrollY)

    -- Upgrades
    for i, up in ipairs(upgrades) do
        love.graphics.draw(up.imgObj, up.x, up.y, 0, up.escala, up.escala)

        local texto = (up.tipo == "clique")
            and ("Clique +" .. up.valor)
            or ("Auto +" .. up.valor .. "/s")

        love.graphics.print(texto .. " - " .. up.custo .. " pts",
            up.x, up.y + up.altura + 5)
    end

    love.graphics.pop()

    love.graphics.print("Pontos: " .. pontos, 50, 50)
    love.graphics.print("CPS: " .. cliquesPorSegundo, 50, 70)

    love.graphics.print("versão 1.0", 650, 580)
end
