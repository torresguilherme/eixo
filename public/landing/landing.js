// Landing do EIXO: troca de idioma (PT/EN/ES) e melhorias progressivas
// (jornada em abas, calculadora de custo, revelação ao rolar e topo fixo).
// Sem JavaScript, o conteúdo em português continua completo e utilizável.
//
// O português é lido da própria página na carga: o HTML é a fonte única do
// texto em PT, e idiomas.js guarda só as traduções (window.EIXO_IDIOMAS).
(function () {
  'use strict';

  var IDIOMAS = { pt: {} };
  var traducoes = window.EIXO_IDIOMAS || {};
  Object.keys(traducoes).forEach(function (codigo) { IDIOMAS[codigo] = traducoes[codigo]; });

  var idiomaAtual = 'pt';
  var aoTrocarIdioma = [];

  function texto(chave) {
    var dic = IDIOMAS[idiomaAtual] || IDIOMAS.pt;
    return dic[chave] != null ? dic[chave] : IDIOMAS.pt[chave];
  }

  function paresDeAtributo(el) {
    return el.getAttribute('data-i18n-attr').split(',').map(function (par) {
      var partes = par.split(':');
      return { attr: (partes[0] || '').trim(), chave: (partes[1] || '').trim() };
    }).filter(function (par) { return par.attr && par.chave; });
  }

  // Lê o português da página antes de qualquer troca, para poder voltar a ele.
  function capturarPortugues() {
    var pt = IDIOMAS.pt;
    document.querySelectorAll('[data-i18n]').forEach(function (el) {
      var chave = el.getAttribute('data-i18n');
      if (pt[chave] == null) pt[chave] = el.textContent;
    });
    document.querySelectorAll('[data-i18n-html]').forEach(function (el) {
      var chave = el.getAttribute('data-i18n-html');
      if (pt[chave] == null) pt[chave] = el.innerHTML;
    });
    document.querySelectorAll('[data-i18n-alt]').forEach(function (el) {
      var chave = el.getAttribute('data-i18n-alt');
      if (pt[chave] == null) pt[chave] = el.getAttribute('alt');
    });
    document.querySelectorAll('[data-i18n-attr]').forEach(function (el) {
      paresDeAtributo(el).forEach(function (par) {
        if (pt[par.chave] == null) pt[par.chave] = el.getAttribute(par.attr);
      });
    });
    pt['meta.title'] = document.title;
  }

  function aplicarIdioma(codigo) {
    if (!IDIOMAS[codigo]) codigo = 'pt';
    idiomaAtual = codigo;

    document.querySelectorAll('[data-i18n]').forEach(function (el) {
      var valor = texto(el.getAttribute('data-i18n'));
      if (valor != null) el.textContent = valor;
    });
    document.querySelectorAll('[data-i18n-html]').forEach(function (el) {
      var valor = texto(el.getAttribute('data-i18n-html'));
      if (valor != null) el.innerHTML = valor;
    });
    document.querySelectorAll('[data-i18n-alt]').forEach(function (el) {
      var valor = texto(el.getAttribute('data-i18n-alt'));
      if (valor != null) el.setAttribute('alt', valor);
    });
    document.querySelectorAll('[data-i18n-attr]').forEach(function (el) {
      paresDeAtributo(el).forEach(function (par) {
        var valor = texto(par.chave);
        if (valor != null) el.setAttribute(par.attr, valor);
      });
    });

    document.title = texto('meta.title');
    document.documentElement.lang = codigo === 'pt' ? 'pt-BR' : codigo;
    document.querySelectorAll('[data-idioma]').forEach(function (botao) {
      botao.setAttribute('aria-pressed', botao.getAttribute('data-idioma') === codigo ? 'true' : 'false');
    });

    try { localStorage.setItem('eixo-idioma', codigo); } catch (erro) { /* modo privado */ }
    aoTrocarIdioma.forEach(function (fn) { fn(); });
  }

  function initIdiomas() {
    capturarPortugues();
    document.querySelectorAll('[data-idioma]').forEach(function (botao) {
      botao.addEventListener('click', function () { aplicarIdioma(botao.getAttribute('data-idioma')); });
    });
    var salvo = null;
    try { salvo = localStorage.getItem('eixo-idioma'); } catch (erro) { /* modo privado */ }
    if (salvo && salvo !== 'pt' && IDIOMAS[salvo]) aplicarIdioma(salvo);
  }

  // Jornada: as etapas funcionam como abas (as setas do teclado trocam de etapa).
  // Com movimento permitido, as etapas avançam sozinhas enquanto a seção está
  // na tela; o cursor ou o foco dentro dela pausam, e escolher uma etapa ou
  // apertar o botão de pausa para a troca automática.
  function initAbas() {
    var raiz = document.querySelector('[data-abas]');
    if (!raiz) return;
    var abas = Array.prototype.slice.call(raiz.querySelectorAll('[data-aba]'));
    var paineis = Array.prototype.slice.call(raiz.querySelectorAll('[data-painel]'));
    if (!abas.length || !paineis.length) return;

    var INTERVALO = 6500;
    var botao = raiz.querySelector('[data-auto]');
    var podeTocar = movimentoLiberado() && !!botao && 'IntersectionObserver' in window;
    var parado = false;
    var emUso = false;
    var naTela = false;
    var timer = null;

    function agendar() {
      clearTimeout(timer);
      var rodando = podeTocar && !parado && !emUso && naTela;
      raiz.classList.toggle('ex-rodando', rodando);
      if (botao) {
        botao.setAttribute('aria-pressed', parado ? 'true' : 'false');
        botao.classList.toggle('ex-parado', parado);
      }
      if (rodando) timer = setTimeout(avancar, INTERVALO);
    }

    function avancar() {
      var atual = abas.findIndex(function (aba) { return aba.getAttribute('aria-selected') === 'true'; });
      ativar(abas[(atual + 1) % abas.length].getAttribute('data-aba'));
    }

    function ativar(nome) {
      abas.forEach(function (aba) {
        var selecionada = aba.getAttribute('data-aba') === nome;
        aba.setAttribute('aria-selected', selecionada ? 'true' : 'false');
        aba.tabIndex = selecionada ? 0 : -1;
      });
      paineis.forEach(function (painel) {
        var visivel = painel.getAttribute('data-painel') === nome;
        painel.hidden = !visivel;
        if (visivel) {
          painel.classList.remove('ex-surge');
          void painel.offsetWidth;
          painel.classList.add('ex-surge');
        }
      });
      agendar();
    }

    abas.forEach(function (aba) {
      aba.addEventListener('click', function () {
        parado = true;
        ativar(aba.getAttribute('data-aba'));
      });
      aba.addEventListener('keydown', function (evento) {
        var passo = evento.key === 'ArrowRight' ? 1 : evento.key === 'ArrowLeft' ? -1 : 0;
        if (!passo) return;
        evento.preventDefault();
        parado = true;
        var proxima = abas[(abas.indexOf(aba) + passo + abas.length) % abas.length];
        proxima.focus();
        ativar(proxima.getAttribute('data-aba'));
      });
    });

    if (!podeTocar) return;
    botao.hidden = false;
    botao.addEventListener('click', function () {
      parado = !parado;
      agendar();
    });
    raiz.addEventListener('mouseenter', function () { emUso = true; agendar(); });
    raiz.addEventListener('mouseleave', function () { emUso = false; agendar(); });
    raiz.addEventListener('focusin', function (evento) {
      if (evento.target === botao) return;
      emUso = true; agendar();
    });
    raiz.addEventListener('focusout', function () { emUso = false; agendar(); });
    new IntersectionObserver(function (entradas) {
      naTela = entradas[0].isIntersecting;
      agendar();
    }, { threshold: 0.35 }).observe(raiz);
  }

  // Números da faixa sobem de zero até o valor quando aparecem na tela.
  function initContagem() {
    if (!movimentoLiberado() || !('IntersectionObserver' in window)) return;
    var alvos = document.querySelectorAll('[data-contar]');
    if (!alvos.length) return;
    var observador = new IntersectionObserver(function (entradas) {
      entradas.forEach(function (entrada) {
        if (!entrada.isIntersecting) return;
        observador.unobserve(entrada.target);
        contar(entrada.target);
      });
    }, { threshold: 0.6 });
    alvos.forEach(function (alvo) { observador.observe(alvo); });

    function contar(el) {
      var partes = /^(\D*)(\d+)(\D*)$/.exec(el.textContent.trim());
      if (!partes) return;
      var alvo = Number(partes[2]);
      var inicio = null;
      var duracao = 1200;
      function quadro(agora) {
        if (inicio === null) inicio = agora;
        var t = Math.min((agora - inicio) / duracao, 1);
        var suave = 1 - Math.pow(1 - t, 3);
        el.textContent = partes[1] + Math.round(alvo * suave) + partes[3];
        if (t < 1) requestAnimationFrame(quadro);
      }
      requestAnimationFrame(quadro);
    }
  }

  // Listas em cascata: cada item recebe a sua posição (--i) para o atraso no CSS.
  function initCascata() {
    document.querySelectorAll('[data-cascata]').forEach(function (lista) {
      Array.prototype.forEach.call(lista.children, function (item, indice) {
        item.style.setProperty('--i', indice);
      });
    });
  }

  function movimentoLiberado() {
    return !window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  }

  // Comparativo: custo de 12 meses de um CRM cobrado por usuário contra o EIXO
  // numa VPS, cujo custo não depende do número de pessoas na equipe.
  function initCusto() {
    var raiz = document.querySelector('[data-custo]');
    if (!raiz) return;
    var saida = {};
    raiz.querySelectorAll('[data-custo-saida]').forEach(function (el) {
      saida[el.getAttribute('data-custo-saida')] = el;
    });
    var brl = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL', maximumFractionDigits: 0 });

    function valorDe(nome) {
      var campo = raiz.querySelector('[data-custo-campo="' + nome + '"]');
      return campo ? Number(campo.value) : 0;
    }
    function escrever(nome, valor) {
      if (saida[nome]) saida[nome].textContent = valor;
    }
    function atualizar() {
      var usuarios = valorDe('usuarios');
      var preco = valorDe('preco');
      var vps = valorDe('vps');
      var assinatura = usuarios * preco * 12;
      var eixo = vps * 12;
      escrever('usuarios', usuarios);
      escrever('preco', brl.format(preco));
      escrever('vps', brl.format(vps));
      escrever('assinatura', brl.format(assinatura));
      escrever('eixo', brl.format(eixo));
      escrever('diferenca', brl.format(Math.max(assinatura - eixo, 0)));
    }

    // O quadro da economia dá um pulso a cada mudança, para o olho seguir o valor.
    var destaque = saida.diferenca ? saida.diferenca.parentElement : null;
    function pulsar() {
      if (!destaque) return;
      destaque.classList.remove('ex-pulsa');
      void destaque.offsetWidth;
      destaque.classList.add('ex-pulsa');
    }

    aoTrocarIdioma.push(atualizar);
    raiz.querySelectorAll('[data-custo-campo]').forEach(function (campo) {
      campo.addEventListener('input', function () { atualizar(); pulsar(); });
    });
    atualizar();
  }

  // Revelação ao rolar: o bloco aparece e sobe ao entrar na tela. A classe
  // ex-anima no <html> só é posta aqui, depois de confirmar que o movimento é
  // permitido e que o navegador observa a rolagem; sem ela (ou sem JavaScript),
  // o CSS nunca esconde nada.
  function initRevelar() {
    var alvos = Array.prototype.slice.call(document.querySelectorAll('[data-animar], [data-cascata]'));
    if (!alvos.length) return;
    if (!movimentoLiberado() || !('IntersectionObserver' in window)) return;
    document.documentElement.classList.add('ex-anima');

    alvos.forEach(function (alvo) {
      var irmaos = Array.prototype.filter.call(alvo.parentElement.children, function (filho) {
        return filho.hasAttribute('data-animar');
      });
      var indice = irmaos.indexOf(alvo);
      if (indice > 0) alvo.style.transitionDelay = Math.min(indice, 5) * 70 + 'ms';
    });

    var observador = new IntersectionObserver(function (entradas) {
      entradas.forEach(function (entrada) {
        if (!entrada.isIntersecting) return;
        entrada.target.classList.add('ex-visivel');
        observador.unobserve(entrada.target);
      });
    }, { rootMargin: '0px 0px -8% 0px', threshold: 0.08 });
    alvos.forEach(function (alvo) { observador.observe(alvo); });
  }

  // Topo: sombra ao rolar e barra de progresso de leitura.
  function initTopo() {
    var topo = document.querySelector('.ex-topo');
    if (!topo) return;
    var progresso = topo.querySelector('.ex-progresso span');
    function aoRolar() {
      topo.classList.toggle('ex-rolado', window.scrollY > 8);
      if (!progresso) return;
      var alcance = document.documentElement.scrollHeight - window.innerHeight;
      var parte = alcance > 0 ? Math.min(Math.max(window.scrollY / alcance, 0), 1) : 0;
      progresso.style.transform = 'scaleX(' + parte.toFixed(4) + ')';
    }
    window.addEventListener('scroll', aoRolar, { passive: true });
    window.addEventListener('resize', aoRolar, { passive: true });
    aoRolar();
  }

  function pronto() {
    initCascata();
    initAbas();
    initCusto();
    initContagem();
    initRevelar();
    initTopo();
    initIdiomas();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', pronto);
  } else {
    pronto();
  }
})();
