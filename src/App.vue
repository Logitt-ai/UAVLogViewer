<template>
    <div id="app" style="height: 100%;">
        <router-view/>
    </div>
</template>

<script>
export default {
    name: 'App'
}
</script>

<style>

@font-face {
    font-family: 'Nunito Sans';
    font-style: normal;
    font-weight: 400;
    font-display: swap;
    src: url('./assets/fonts/NunitoSans-Regular.ttf') format('truetype');
}

 #app {
    font-family: 'Nunito Sans', sans-serif;
    -webkit-font-smoothing: antialiased;
    -moz-osx-font-smoothing: grayscale;
 }

 html,
body {
    overscroll-behavior-y: contain;
}

</style>
